#!/usr/bin/env bash
set -euo pipefail
work=$(cd "$(dirname "$0")" && pwd)
root="$work/source"
out="$work/fixpoint"
mkdir "$out"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_ARM64_PIPELINE MEH_ARM64_CORO_ARGS
snapshot() { (cd "$root"; rg --files mehc stdlib -g "*.meh" -g "*.c" -g "*.h" -g "*.s" -g "*.ll" | LC_ALL=C sort | xargs shasum -a 256); }
snapshot > "$out/sources.sha256"
builder="$work/../coro-native-recovery/cfg-all-fixpoint/third"
for generation in first second third; do
 if ! MEH_CACHE_DIR="$out/$generation-cache" /usr/bin/time -p "$builder" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib -Obalanced --force -o "$out/$generation" > "$out/$generation.log" 2>&1; then cat "$out/$generation.log" >&2; exit 1; fi
 builder="$out/$generation"
 "$builder" version > "$out/$generation.version"
done
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$root/scripts/selfhost-lib.sh"
selfhost_compare "$out/second" "$out/third" "$out"
selfhost_hash "$out/third" "$out" > "$out/normalised.sha256"
shasum -a 256 "$out/first" "$out/second" "$out/third" > "$out/programs.sha256"
snapshot > "$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
echo 'three-generation native fixpoint passed; source guard matched' > "$out/DONE"
