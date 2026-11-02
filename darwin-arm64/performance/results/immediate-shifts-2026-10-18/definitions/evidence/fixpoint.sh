#!/bin/bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-arm64-shifts-20261018
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
snapshot() { (cd "$root"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | xargs shasum -a 256); }
snapshot > "$out/fixpoint-sources.sha256"
builder="$out/first"
for generation in second third; do
 if ! gtimeout -k 5 600 "$builder" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/$generation" > "$out/$generation.build.log" 2>&1; then cat "$out/$generation.build.log"; exit 1; fi
 builder="$out/$generation"
 echo "$generation built"
done
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
selfhost_compare "$out/second" "$out/third" "$out"
selfhost_hash "$out/third" "$out" > "$out/normalised.sha256"
snapshot > "$out/fixpoint-sources-after.sha256"
cmp "$out/fixpoint-sources.sha256" "$out/fixpoint-sources-after.sha256"
shasum -a 256 "$out/first" "$out/second" "$out/third" > "$out/compilers.sha256"
echo 'native fixpoint and source guard passed'
