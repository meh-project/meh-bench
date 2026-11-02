#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon128-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-neon128u"
{
 echo '#define MATCH_NEON 1'
 echo '#define MATCH_UNROLL 1'
 cat "$out/match_wide_unrolled.c"
} > "$out/stdlib/deflate/match_wide.c"
cp "$out/stdlib/deflate/match_wide.c" "$out/neon128u.c"
if ! /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/neon128u" > "$out/neon128u.build.log" 2>&1; then cat "$out/neon128u.build.log"; exit 1; fi
