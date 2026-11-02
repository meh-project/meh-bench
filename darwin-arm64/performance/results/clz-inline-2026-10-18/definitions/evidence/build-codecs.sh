#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-clz-code-index-20261018
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-codecs"
for variant in baseline distance both; do
 cp "$out/baseline-deflate-tokens.meh" "$out/stdlib/deflate/tokens.meh"
 cp "$out/baseline-gzip-tokens.meh" "$out/stdlib/gzip/tokens.meh"
 if [[ $variant != baseline ]]; then perl "$out/code-index.pl" "$variant" "$out/stdlib/deflate/tokens.meh" "$out/stdlib/gzip/tokens.meh"; fi
 cp "$out/stdlib/deflate/tokens.meh" "$out/$variant/deflate-tokens.meh"
 cp "$out/stdlib/gzip/tokens.meh" "$out/$variant/gzip-tokens.meh"
 if ! "$out/compiler" build "$root/bench/gzip/compare/meh/compress.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/$variant/compress" > "$out/$variant/build.log" 2>&1; then cat "$out/$variant/build.log"; exit 1; fi
 echo "$variant built"
done
