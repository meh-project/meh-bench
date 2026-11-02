#!/bin/bash
set -euo pipefail
out=/tmp/meh-arm64-shifts-20261018
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/gzip-check-cache"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
if ! bash /Users/orb/src/meh/tests/gzip/gzip_differential_test.sh "$out/wrapper" > "$out/gzip-differential.log" 2>&1; then cat "$out/gzip-differential.log"; exit 1; fi
echo 'gzip differential passed'
