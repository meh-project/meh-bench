#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-fresh-concat
out=$base/manual-fallback
[[ -f $base/selfhost/DONE && ! -e $out/DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 )) || exit 1
mkdir -p "$out/tmp"
shasum -a 256 "$base/manual-fallback.sh" "$main/bench/darwin-arm64/string_operator_lifetimes.meh" "$base/selfhost/stages/third" "$base/compiler-pairs/builders/baseline" "$base/emitted/toolchain/bin/llvm-mc" /opt/homebrew/opt/llvm/bin/llvm-mc > "$out/inputs.sha256"
ruby - "$main/bench/darwin-arm64/string_operator_lifetimes.meh" "$out/fixture.meh" <<'RUBY'
s=File.read(ARGV[0]); marker='fn operatorChain(row:int64) string'
raise 'one actual function' unless s.scan(marker).size==1
File.write(ARGV[1],s.sub(marker,"@manual\n"+marker))
RUBY
export TMPDIR=$out/tmp MEH_LLVM_PREFIX=$base/emitted/toolchain MEH_BACKEND_OBJECT_ONLY=1 MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_PROFILE MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_CORO_STATS
for role in baseline candidate; do
 producer=$base/compiler-pairs/builders/baseline
 [[ $role != candidate ]] || producer=$base/selfhost/stages/third
 mkdir "$out/$role"
 export MEH_CAPTURE_DIR=$out/$role
 if ! gtimeout -k 5 90 "$producer" build "$out/fixture.meh" --stdlib "$main/stdlib" --runtime full -O balanced --force -o "$out/program.o" > "$out/$role/build.log" 2>&1; then cat "$out/$role/build.log"; exit 1; fi
done
ruby - "$out" <<'RUBY' > "$out/check.log"
out=ARGV[0]
%w[baseline candidate].each do |role|
 text=File.read(out+'/'+role+'/assembly.s')
 body=text.split(/^_operatorChain:\n/,2).fetch(1).split(/^\.globl /,2).first
 counts=[body.scan(/\bbl _mehfn\.strConcat\b/).size,body.scan(/\bbl _mehfn\.strAppend\b/).size]
 raise 'manual concatenation fallback '+role unless counts==[12,0]
 puts role+': manual operatorChain 12 concat, 0 append'
end
RUBY
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
printf 'Manual fallback verified from the actual fixture with only its chain function annotated manual. Object/assembly inspection only; no execution or leak result is claimed for this derivative. Existing manual semantic families run separately.\n' > "$out/DONE"
