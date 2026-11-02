#!/bin/bash
set -euo pipefail
out=/tmp/meh-stream-short-copy-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
build() {
 if ! "$compiler" build "$@" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force > "$out/final-current.log" 2>&1; then cat "$out/final-current.log"; exit 1; fi
 cat "$out/final-current.log" >> "$out/final-build.log"
}
build /Users/orb/src/meh/bench/gzip/compare/meh/gunzip_stream.meh -o "$out/stream/production"
build /Users/orb/src/meh/bench/gzip/compare/meh/gunzip_stream.meh --strip=never -o "$out/stream/production-symbols"
build "$out/coroutine.meh" -o "$out/stream/coroutine-final"
build "$out/coroutine.meh" --strip=never -o "$out/stream/coroutine-final-symbols"
build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh -o "$out/compress-final"
build /Users/orb/src/meh/bench/gzip/compare/meh/decompress.meh -o "$out/production-final"
