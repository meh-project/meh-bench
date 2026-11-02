#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-words-20261018
cmp "$out/tokens-locals.meh" "$out/stdlib/deflate/tokens.meh"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-locals"
if ! /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --strip never --force -o "$out/locals-symbols" > "$out/locals-symbols.build.log" 2>&1; then cat "$out/locals-symbols.build.log"; exit 1; fi
