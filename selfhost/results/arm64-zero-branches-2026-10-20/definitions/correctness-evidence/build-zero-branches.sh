#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-zero-branches-20261020
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/zero-branches
out=$work/build
producer=$base/addsub-compact/selfhost/stages/third
[[ -f $base/addsub-compact/focused-object-cost/DONE && ! -e $out ]] || { printf 'missing rollback verification or output already exists\n' >&2; exit 1; }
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
shasum -a 256 -c "$base/addsub-compact/selfhost/stages.sha256" > "$out/producer-verification"
printf 'Fresh experimental integer-zero-branch compiler, compact ordinary storage, cache15, static runtime/stdlib, O2, generic/neon. Correctness preparation only, not timing evidence. No competing builds/tests.\n' > "$out/policy"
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
printf 'Fresh isolated zero-branch compiler build and source/inventory/producer/input/revision guards passed. Semantic/policy/selfhost/performance gates remain required.\n' > "$out/DONE"
