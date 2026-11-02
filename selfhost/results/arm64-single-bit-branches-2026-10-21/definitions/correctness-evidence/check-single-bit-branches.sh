#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-single-bit-branches-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches
out=$base/focused-v1
compiler=$base/build/mehc
wrapper=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh
[[ -f $base/build/DONE && ! -e $out ]] || { printf 'missing fresh candidate build or existing output\n' >&2; exit 1; }
mkdir "$out"
cd "$tree"
ulimit -c 0
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS
# Only the negative-mask fallback fixture was extended after this build. Verify
# unchanged compiled inputs and snapshot current test inputs separately.
awk '$2 !~ /^bench\//' "$base/build/sources.sha256" > "$out/compiler-inputs.sha256"
shasum -a 256 -c "$out/compiler-inputs.sha256" > "$out/source-before-check"
rg --files mehc stdlib scripts bench/darwin-arm64 -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' -g '*.sh' -g '*.pl' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done > "$out/test-inputs.sha256"
shasum -a 256 -c "$base/build/compiler.sha256" > "$out/compiler-before-check"
shasum -a 256 "$0" "$wrapper" > "$out/drivers.sha256"
# The reused static wrapper supplies root stdlib only when a call omits it.
# All explicit family paths use the candidate checkout; prove their contents agree.
(cd "$tree"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$out/candidate-stdlib.sha256"
(cd "$root"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$out/root-stdlib.sha256"
cmp "$out/candidate-stdlib.sha256" "$out/root-stdlib.sha256"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
if ! MEH_VALIDATION_COMPILER="$compiler" MEHC="$wrapper" bash "$tree/bench/darwin-arm64/run.sh" check_scalar_local_cache > "$out/check.log" 2>&1; then
 tail -n 80 "$out/check.log" >&2; exit 1
fi
shasum -a 256 -c "$out/test-inputs.sha256" > "$out/source-after-check"
shasum -a 256 -c "$base/build/compiler.sha256" > "$out/compiler-after-check"
shasum -a 256 -c "$out/drivers.sha256" > "$out/driver-after-check"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf 'focused candidate revision changed\n' >&2; exit 1; }
printf 'Existing scalar local-cache family passes on the fresh single-bit-mask candidate, including both backends, zero/mask width truth tables, effects, fallback semantics, long branch shapes and original allocation/frame assertions. Further policy/selfhost/performance gates remain required; no promotion.\n' > "$out/DONE"
cat "$out/check.log"
