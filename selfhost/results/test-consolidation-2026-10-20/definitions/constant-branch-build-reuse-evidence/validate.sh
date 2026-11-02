#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/constant-branch-test-consolidation
out=$work/validation
tree=/tmp/meh-arm64-madd-factor-20261021
compiler=$base/madd-factor/selfhost/stages/third
old=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh
[[ -f $base/madd-factor/wider/DONE && ! -e $out ]] || { echo 'missing completed serial verification or output exists' >&2; exit 1; }
mkdir "$out"
cd "$root"
ulimit -c 0
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE_OUTPUT MEH_LEAK MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_TEST_VERBOSE_DIRECT
snapshot() { git ls-files -z -- mehc stdlib scripts bench/darwin-arm64 | xargs -0 shasum -a 256; }
snapshot > "$out/sources.sha256"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
git diff --binary > "$out/source-before.patch"
shasum -a 256 -c "$base/madd-factor/selfhost/stages.sha256" > "$out/producer-before-check"
(cd "$tree"; shasum -a 256 -c "$base/madd-factor/wider/inventory-after.sha256") > "$out/producer-source-before-check"
shasum -a 256 "$0" "$compiler" "$old" "$work/prepare.rb" > "$out/drivers.sha256"
cat > "$out/compiler.sh" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-arm64-resume-20261020/bloat-review/constant-branch-test-consolidation/validation
{
 printf '%q ' "${MEH_BACKEND:-darwin-arm64}" "$@"
 printf '\n'
} >> "$out/build-calls.log"
backend=${MEH_BACKEND:-darwin-arm64}
if /tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh "$@" > "$out/$backend.build.log" 2>&1; then rc=0; else rc=$?; fi
cat "$out/$backend.build.log"
exit "$rc"
WRAPPER
chmod +x "$out/compiler.sh"
shasum -a 256 "$out/compiler.sh" >> "$out/drivers.sha256"
if ! MEH_ARM64_PIPELINE=neon MEH_VALIDATION_COMPILER="$compiler" MEHC="$out/compiler.sh" bash "$root/bench/darwin-arm64/run.sh" check_constant_branches > "$out/check.log" 2>&1; then
 cat "$out/check.log" >&2; exit 1
fi
ruby - "$out/build-calls.log" > "$out/invocation-check" <<'RUBY'
require 'shellwords'
calls=File.readlines(ARGV.fetch(0)).map{|line|Shellwords.split(line)}
raise 'expected exactly two compiler calls' unless calls.size==2
raise 'wrong backend order' unless calls.map(&:first)==%w[darwin-arm64 llvm]
raise 'wrong command or fixture' unless calls.all?{|r|r[1]=='build' && r[2]=='/Users/orb/src/meh/bench/darwin-arm64/constant_branches/main.meh'}
raise 'direct verbose output missing or leaked into LLVM call' unless calls[0].include?('-v') && !calls[1].include?('-v')
puts 'Exactly two existing semantic compiler builds; only direct requests verbose output. The existing family validates both semantic outputs, both standalone memory runs and its reused direct tool log.'
RUBY
snapshot > "$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
shasum -a 256 -c "$out/drivers.sha256" > "$out/driver-after-check"
shasum -a 256 -c "$base/madd-factor/selfhost/stages.sha256" > "$out/producer-after-check"
(cd "$tree"; shasum -a 256 -c "$base/madd-factor/wider/inventory-after.sha256") > "$out/producer-source-after-check"
git status --short > "$out/status-after"
git diff --binary > "$out/source-after.patch"
cmp "$out/status-before" "$out/status-after"
cmp "$out/source-before.patch" "$out/source-after.patch"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { echo 'revision changed' >&2; exit 1; }
printf 'Existing constant-branch family passes all semantics/memory/pipeline checks using exactly two builds; all closing source/producer/driver/revision/status guards pass. No compiler-source change.\n' > "$out/DONE"
cat "$out/check.log" "$out/invocation-check"
