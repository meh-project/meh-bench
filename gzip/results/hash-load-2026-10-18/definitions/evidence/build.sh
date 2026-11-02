#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-words-20261018
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon
for variant in baseline shared packed combined; do
 cp "$out/tokens-$variant.meh" "$out/stdlib/deflate/tokens.meh"
 export MEH_CACHE_DIR="$out/cache-$variant"
 if ! "$compiler" build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/$variant" > "$out/$variant.build.log" 2>&1; then cat "$out/$variant.build.log"; exit 1; fi
 echo "$variant built"
done
