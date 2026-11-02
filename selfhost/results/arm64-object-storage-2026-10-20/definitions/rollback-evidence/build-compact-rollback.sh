#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review
out=$base/main-compact-rollback
producer=$base/main-relative-rpaths/selfhost/stages/third
[[ -f $base/main-relative-rpaths/selfhost/DONE && ! -e $out ]] || { printf 'missing validated producer or existing output\n' >&2; exit 1; }
mkdir "$out"
cd "$root"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_PROFILE_OUTPUT MEH_MEMORY_STATS MEH_CORO_STATS
snapshot() {
 rg --files mehc stdlib scripts bench/darwin-arm64/canonical_object_storage -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' -g '*.sh' -g '*.pl' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
}
snapshot > "$out/sources.sha256"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
git diff --binary > "$out/source-before.patch"
shasum -a 256 "$0" "$producer" > "$out/inputs.sha256"
if ! MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache" "$producer" build "$root/mehc" --stdlib "$root/stdlib" -O2 --cpu generic --runtime full --static-runtime --static-stdlib --force -o "$out/mehc" > "$out/build.log" 2>&1; then
 cat "$out/build.log" >&2; exit 1
fi
shasum -a 256 "$out/mehc" > "$out/compiler.sha256"
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-after-check"
snapshot > "$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
git status --short > "$out/status-after"
git diff --binary > "$out/source-after.patch"
cmp "$out/source-before.patch" "$out/source-after.patch"
cmp "$out/status-before" "$out/status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf 'rollback build revision changed\n' >&2; exit 1; }
printf 'Fresh compact-layout rollback compiler built; source/inventory/input/status/revision checks passed.\n' > "$out/build-DONE"
