#!/bin/bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-arm64-shifts-20261018
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
if ! gtimeout -k 5 600 /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/first" > "$out/first.build.log" 2>&1; then cat "$out/first.build.log"; exit 1; fi
