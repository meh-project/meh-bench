#!/bin/bash
set -euo pipefail
out=/tmp/meh-arm64-shifts-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/app-cache-baseline"
if ! /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/baseline" > "$out/baseline.build.log" 2>&1; then cat "$out/baseline.build.log"; exit 1; fi
