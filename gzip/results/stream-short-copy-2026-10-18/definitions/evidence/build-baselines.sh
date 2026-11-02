#!/bin/bash
set -euo pipefail
out=/tmp/meh-stream-short-copy-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
build() {
 if ! "$compiler" build "$@" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force > "$out/baselines-current.log" 2>&1; then cat "$out/baselines-current.log"; exit 1; fi
 cat "$out/baselines-current.log" >> "$out/baselines-build.log"
}
build "$out/coroutine.meh" -o "$out/stream/coroutine-baseline"
build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh -o "$out/compress-baseline"
build /Users/orb/src/meh/bench/gzip/compare/meh/decompress.meh -o "$out/baseline"
build /Users/orb/src/meh/bench/gzip/compare/meh/gunzip_stream.meh --strip=never -o "$out/stream/baseline-symbols"
