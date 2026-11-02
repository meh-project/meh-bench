#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/addsub-compact
out=$base/ubsan-consolidation
real=$base/main-compact-rollback/selfhost/stages/third
test_file=$root/tests/toolchain/darwin_arm64_ubsan_test.sh
[[ -f $work/CONFIRMED && ! -e $out ]] || { printf 'missing completed confirmation or output exists\n' >&2; exit 1; }
cd "$root"
[[ $(git branch --show-current) == main ]] || { printf 'expected main worktree\n' >&2; exit 1; }
mkdir "$out"
shasum -a 256 -c "$base/ubsan-consolidation-inputs.sha256" > "$out/draft-input-check"
shasum -a 256 -c "$work/measurement-drivers.sha256" > "$out/producer-tools-before-check"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
snapshot() { git ls-files -z --cached --others --exclude-standard -- mehc stdlib scripts mehkfile | xargs -0 shasum -a 256; }
snapshot > "$out/compiler-inputs-before.sha256"
cp "$test_file" "$out/original-test.sh"
cp "$base/darwin_arm64_ubsan_consolidated.sh" "$test_file"
sh -n "$test_file"
git diff --binary -- tests/toolchain/darwin_arm64_ubsan_test.sh > "$out/applied.patch"
printf 'call\tcommand\tbackend\tsource\tverbose\tstatus\n' > "$out/compiler-calls.tsv"
cat > "$out/compiler.sh" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
trace=$MEH_UBSAN_REVIEW_TRACE
real=$MEH_UBSAN_REVIEW_COMPILER
call=$(wc -l < "$trace/compiler-calls.tsv")
call=$((call))
cell=$trace/call-$call
mkdir "$cell"
printf '%s\0' "$@" > "$cell/arguments.nul"
printf '%q ' "$@" > "$cell/arguments.sh"
printf '\n' >> "$cell/arguments.sh"
backend=$(printenv MEH_BACKEND || true)
if [[ -z $backend ]]; then backend=darwin-arm64; fi
verbose=no
for argument in "$@"; do if [[ $argument == --verbose ]]; then verbose=yes; fi; done
if "$real" "$@" > "$cell/stdout" 2> "$cell/stderr"; then result=0; else result=$?; fi
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$call" "$1" "$backend" "$2" "$verbose" "$result" >> "$trace/compiler-calls.tsv"
cat "$cell/stdout"
cat "$cell/stderr" >&2
exit "$result"
WRAPPER
chmod +x "$out/compiler.sh"
export MEH_UBSAN_REVIEW_TRACE=$out MEH_UBSAN_REVIEW_COMPILER=$real
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE_OUTPUT MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon
ulimit -c 0
shasum -a 256 "$0" "$real" "$out/compiler.sh" "$test_file" > "$out/drivers.sha256"
if sh "$test_file" "$out/compiler.sh" "$root/stdlib" > "$out/test.log" 2>&1; then
 printf 'Affected UBSan family passed\n'
else
 result=$?
 tail -n 80 "$out/test.log" >&2
 exit "$result"
fi
ruby <<'RUBY'
require 'csv'
out = ENV.fetch('MEH_UBSAN_REVIEW_TRACE')
rows = CSV.read("#{out}/compiler-calls.tsv", headers: true, col_sep: "\t")
raise 'unexpected compiler invocation count' unless rows.size == 17
raise 'compiler invocation failed' unless rows.all? { |r| r.fetch('status') == '0' }
builds = rows.select { |r| r.fetch('command') == 'build' }
raise 'expected sixteen builds' unless builds.size == 16
%w[llvm darwin-arm64].each do |backend|
 raise "expected eight #{backend} builds" unless builds.count { |r| r.fetch('backend') == backend } == 8
end
raise 'expected one IR emission' unless rows.count { |r| r.fetch('command') == 'emit-ir' } == 1
verbose = rows.select { |r| r.fetch('verbose') == 'yes' }
raise 'wrong verbose row' unless verbose.size == 1 &&
 verbose[0].fetch('backend') == 'darwin-arm64' &&
 verbose[0].fetch('source').end_with?('/minimum_literal/main.meh')
raise 'missing complete family result' unless File.read("#{out}/test.log").include?('darwin_arm64_ubsan_test: 16 backend-fixture checks passed')
File.write("#{out}/invocation-check", "Sixteen builds (eight per backend), one independent IR emission, one warm direct minimum-literal verbose row; all programme assertions passed.\n")
RUBY
cmp "$base/darwin_arm64_ubsan_consolidated.sh" "$test_file"
snapshot > "$out/compiler-inputs-after.sha256"
cmp "$out/compiler-inputs-before.sha256" "$out/compiler-inputs-after.sha256"
shasum -a 256 -c "$out/drivers.sha256" > "$out/driver-after-check"
shasum -a 256 -c "$work/measurement-drivers.sha256" > "$out/producer-tools-after-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf 'main revision changed during verification\n' >&2; exit 1; }
git diff --check
git status --short > "$out/status-after"
printf 'Existing complete UBSan family passed with sixteen runtime rows and all closing compiler/source/tool/revision guards. No compiler source changed; no unrelated self-host or release validation claimed.\n' > "$out/DONE"
