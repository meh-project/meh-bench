#!/usr/bin/env bash
set -euo pipefail
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/single-bit-branches
tree=/tmp/meh-arm64-single-bit-branches-20261021
out=$work/range
wrapper=$base/capture-addsub-compact-link.sh
[[ -f $work/policies/DONE ]] || exit 1
if [[ -e $out ]]; then
 [[ ${MEH_RANGE_RESUME:-0} == 1 && ! -f $out/DONE ]] || exit 1
 awk -v driver="$0" '$2 != driver' "$out/inputs.sha256" > "$out/resume-inputs.sha256"
 shasum -a 256 -c "$out/resume-inputs.sha256" > "$out/resume-input-check"
 (cd "$tree"; shasum -a 256 -c "$work/focused-v1/test-inputs.sha256") > "$out/resume-source-check"
 cp "$out/inputs.sha256" "$out/inputs-before-driver-fix.sha256"
else
 mkdir "$out"
fi
cd "$tree"
ulimit -c 0
compiler=$work/build/mehc
predecessor=$base/zero-branches/selfhost/stages/third
cxx=$(sh scripts/llvm-tool.sh clang++)
nm=$(sh scripts/llvm-tool.sh llvm-nm)
objdump=$(sh scripts/llvm-tool.sh llvm-objdump)
source bench/darwin-arm64/runner/checks/08_numeric_codegen.sh
ruby - "$out/probe.meh" <<'RUBY'
File.open(ARGV.fetch(0), 'w') do |f|
 [['farEq', '(value & (-9223372036854775808)) == 0'], ['farNe', '0 != (1 & value)']].each do |name, condition|
  f.puts "fn #{name}(value:int64) int64\n{\n\ttotal = value\n\tif #{condition}\n\t{"
  9000.times { f.puts "\t\ttotal += 1" }
  f.puts "\t}\n\tret total\n}\n"
 end
 f.puts <<~MEH
 fn main() int64
 {
 	if farEq(0) != 9000 or farEq(-9223372036854775808) != -9223372036854775808 { println("far equality failed"); ret 1 }
 	if farNe(0) != 0 or farNe(1) != 9001 or farNe(-1) != 8999 { println("far inequality failed"); ret 2 }
 	println("single bit range ok")
 	ret 0
 }
 MEH
end
RUBY
printf 'single bit range ok\n' > "$out/expected"
shasum -a 256 "$0" "$wrapper" "$compiler" "$predecessor" "$cxx" "$nm" "$objdump" "$out/probe.meh" > "$out/inputs.sha256"
shasum -a 256 -c "$work/focused-v1/test-inputs.sha256" > "$out/source-before-check"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE_OUTPUT MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK
for role in predecessor candidate llvm; do
 cell=$out/$role
 mkdir -p "$cell"
 builder=$compiler
 backend=darwin-arm64
 if [[ $role == predecessor ]]; then builder=$predecessor; fi
 if [[ $role == llvm ]]; then backend=llvm; fi
if [[ ${MEH_RANGE_RESUME:-0} == 1 && $role != llvm ]]; then
 cmp "$out/expected" "$cell/stdout"
 [[ ! -s $cell/stderr && -s $cell/farEq.disassembly && -s $cell/farNe.disassembly ]]
 continue
fi
if ! MEH_BACKEND="$backend" CXX="$wrapper" MEH_FRAME_REAL_CXX="$cxx" MEH_FRAME_CAPTURE="$cell/capture" MEH_FRAME_OUTPUT="$cell/program" MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$cell/cache" \
  gtimeout -k 5 300 "$builder" build "$out/probe.meh" --stdlib "$tree/stdlib" -Obalanced --cpu generic --static --force -o "$cell/program" > "$cell/build.log" 2>&1; then
  cat "$cell/build.log" >&2; exit 1
 fi
 if ! gtimeout -k 5 20 "$cell/program" > "$cell/stdout" 2> "$cell/stderr"; then cat "$cell/stdout" "$cell/stderr" >&2; exit 1; fi
 cmp "$out/expected" "$cell/stdout"
 [[ ! -s $cell/stderr ]]
 if [[ $role != llvm ]]; then
  rg --files "$cell/capture/objects" -g '*-main.o' > "$cell/main-object-paths"
  [[ $(wc -l < "$cell/main-object-paths") -eq 1 ]]
  object=$(cat "$cell/main-object-paths")
  "$nm" -n -g --defined-only "$object" > "$cell/symbols"
  "$objdump" -d --no-show-raw-insn --no-print-imm-hex "$object" > "$cell/disassembly"
  for name in farEq farNe; do slice_object_symbol "$cell/symbols" "$name" "$cell/disassembly" "$cell/$name.disassembly"; done
 fi
 printf '%s build, actual linker capture and semantics passed\n' "$role"
done
ruby - "$out" <<'RUBY'
root = ARGV.fetch(0)
rows = ["role\tfunction\tinstructions\tconditional\tconditional_delta\tlong_delta"]
%w[predecessor candidate].each do |role|
 %w[farEq farNe].each do |name|
  instructions = File.readlines("#{root}/#{role}/#{name}.disassembly").map do |line|
   m = line.match(/^\s*([0-9a-f]+):\s+([a-z][a-z0-9.]*)\s*(.*)$/)
   m && [m[1].to_i(16), m[2], m[3].strip]
  end.compact
  raise "not beyond allocator operation limit: #{role}/#{name}" unless instructions.length > 8192
  if role == 'candidate'
   mnemonic = name == 'farEq' ? 'tbz' : 'tbnz'
   selected = instructions.each_index.select { |i| instructions[i][1] == mnemonic }
   raise "wrong bit branch count" unless selected.length == 1
   i = selected.first
   branch = instructions[i]
   bit = name == 'farEq' ? 63 : 0
   raise "wrong bit" unless branch[2].match(/\A[wx]0, ##{bit}, /)
   near = branch[2].split(',').last.strip.to_i(16) - branch[0]
   long = instructions[i + 1]
   raise 'missing adjacent long branch' unless long[1] == 'b' && long[0] == branch[0] + 4
   distance = long[2].to_i(16) - long[0]
   raise "bad near range #{near}" unless near == 8
   raise "not outside bit-test range #{distance}" unless distance > 32764 && distance <= 1048572
   rows << [role, name, instructions.length, mnemonic, near, distance].join("\t")
  else
   raise 'predecessor unexpectedly selected bit branch' if instructions.any? { |x| %w[tbz tbnz].include?(x[1]) }
   selected = instructions.select { |x| %w[cbz cbnz].include?(x[1]) }
   raise 'missing predecessor zero branch' unless selected.length == 1
   branch = selected.first
   distance = branch[2].split(',').last.strip.to_i(16) - branch[0]
   raise "bad predecessor range #{distance}" unless distance > 32764 && distance <= 1048572
   rows << [role, name, instructions.length, branch[1], distance, 'n/a'].join("\t")
  end
 end
end
File.write("#{root}/summary.tsv", rows.join("\n") + "\n")
RUBY
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
shasum -a 256 -c "$work/focused-v1/test-inputs.sha256" > "$out/source-after-check"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]]
printf 'Three backend executions and actual direct object branch ranges pass; temporary stress adds no permanent fixture or compiler invocation to the scalar family. Not timing evidence.\n' > "$out/DONE"
cat "$out/summary.tsv"
