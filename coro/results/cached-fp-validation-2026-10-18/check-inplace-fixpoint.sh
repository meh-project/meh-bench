#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/coro-loop-cache
out="$work/inplace-fixpoint"
mkdir "$out"
trap 'status=$?; if ((status != 0)); then echo "fixpoint exited $status" > "$out/FAILED"; fi' EXIT
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_PROFILE_OUTPUT
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
(cd "$work"; shasum -a 256 -c source-inplace.sha256) > "$out/source-validation-before"
snapshot_stdlib() { (cd "$root"; rg --files stdlib -g "*.meh" -g "*.c" -g "*.h" -g "*.s" -g "*.ll" | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
snapshot_stdlib > "$out/stdlib-before.sha256"
cp "$work/mehc-inplace" "$out/first"
builder="$out/first"
timeout_bin=$(command -v gtimeout || command -v timeout)
for generation in second third; do
 echo "building $generation"
 if ! "$timeout_bin" -k 5 600 "$builder" build "$work/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/$generation" > "$out/$generation.log" 2>&1; then cat "$out/$generation.log" >&2; exit 1; fi
 builder="$out/$generation"
 "$builder" version > "$out/$generation.version"
 "$builder" check "$root/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$out/$generation.check" 2>&1
done
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$root/scripts/selfhost-lib.sh"
selfhost_compare "$out/second" "$out/third" "$out"
selfhost_hash "$out/third" "$out" > "$out/normalised.sha256"
shasum -a 256 "$out/first" "$out/second" "$out/third" > "$out/programs.sha256"
(cd "$work"; shasum -a 256 -c source-inplace.sha256) > "$out/source-validation-after"
snapshot_stdlib > "$out/stdlib-after.sha256"
cmp "$out/stdlib-before.sha256" "$out/stdlib-after.sha256"
echo 'three-generation native fixpoint passed against private candidate source' > "$out/DONE"
