#!/bin/bash
set -euo pipefail
out=/tmp/meh-decode-refresh-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
for kind in stream memory; do
 if ! "$compiler" build "$out/$kind/main.meh" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --strip=never --force -o "$out/$kind/profile" > "$out/$kind/build.log" 2>&1; then cat "$out/$kind/build.log"; exit 1; fi
done
if ! "$compiler" build "$out/inlining-example.meh" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/inlining-example" > "$out/example.build.log" 2>&1; then cat "$out/example.build.log"; exit 1; fi
"$out/inlining-example"
