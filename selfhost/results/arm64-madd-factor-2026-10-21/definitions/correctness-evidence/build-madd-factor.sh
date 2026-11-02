#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-madd-factor-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/madd-factor
out=$work/build
producer=$base/single-bit-branches/selfhost/stages/third
[[ -f $base/single-bit-branches/profiles/DONE && -f $base/single-bit-branches/RUNTIME_CONFIRMED && ! -e $out ]] || { printf 'missing measured predecessor verification or output already exists\n' >&2; exit 1; }
mkdir -p "$out"
cd "$tree"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS
snapshot() {
 rg --files mehc stdlib scripts bench/darwin-arm64 -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' -g '*.sh' -g '*.pl' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
}
snapshot > "$out/sources.sha256"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
git diff --binary > "$out/source-before.patch"
shasum -a 256 "$0" "$producer" > "$out/inputs.sha256"
shasum -a 256 -c "$base/single-bit-branches/selfhost/stages.sha256" > "$out/producer-verification"
awk '$2 !~ /^bench\//' "$out/sources.sha256" > "$out/compiler-inputs.sha256"
awk '$2 !~ /^bench\//' "$base/single-bit-branches/selfhost/sources.sha256" > "$out/producer-compiler-inputs.sha256"
(cd /tmp/meh-arm64-single-bit-branches-20261021; shasum -a 256 -c "$out/producer-compiler-inputs.sha256") > "$out/producer-source-before-check"
git -C /tmp/meh-arm64-single-bit-branches-20261021 rev-parse HEAD > "$out/producer-source-revision"
git -C /tmp/meh-arm64-single-bit-branches-20261021 status --short > "$out/producer-status-before"
printf 'Fresh experimental MADD factor register compiler, compact ordinary storage, cache17, static runtime/stdlib, O2, generic/neon. Correctness preparation only, not timing evidence. No competing builds/tests.\n' > "$out/policy"
if ! MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache" gtimeout -k 5 300 "$producer" build "$tree/mehc" --stdlib "$tree/stdlib" -O2 --cpu generic --runtime full --static-runtime --static-stdlib --force -o "$out/mehc" > "$out/build.log" 2>&1; then
 cat "$out/build.log" >&2; exit 1
fi
shasum -a 256 "$out/mehc" > "$out/compiler.sha256"
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-after-check"
snapshot > "$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
git diff --binary > "$out/source-after.patch"
git status --short > "$out/status-after"
cmp "$out/source-before.patch" "$out/source-after.patch"
cmp "$out/status-before" "$out/status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf 'candidate revision changed\n' >&2; exit 1; }
(cd /tmp/meh-arm64-single-bit-branches-20261021; shasum -a 256 -c "$out/producer-compiler-inputs.sha256") > "$out/producer-source-after-check"
git -C /tmp/meh-arm64-single-bit-branches-20261021 status --short > "$out/producer-status-after"
cmp "$out/producer-status-before" "$out/producer-status-after"
[[ $(git -C /tmp/meh-arm64-single-bit-branches-20261021 rev-parse HEAD) == "$(cat "$out/producer-source-revision")" ]] || { printf 'producer source revision changed\n' >&2; exit 1; }
printf 'Fresh isolated MADD factor compiler build and source/inventory/producer/input/revision guards passed. Semantic/policy/selfhost/performance gates remain required.\n' > "$out/DONE"
