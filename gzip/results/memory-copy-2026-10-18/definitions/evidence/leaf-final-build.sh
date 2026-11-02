#!/bin/bash
set -euo pipefail
out=/tmp/meh-inflate-tables-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
build() {
 if ! "$compiler" build "$@" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force > "$out/leaf-final-build-current.log" 2>&1; then cat "$out/leaf-final-build-current.log"; exit 1; fi
 cat "$out/leaf-final-build-current.log" >> "$out/leaf-final-build.log"
}
build /Users/orb/src/meh/bench/gzip/compare/meh/decompress.meh -o "$out/production-final"
build /Users/orb/src/meh/bench/gzip/compare/meh/decompress.meh --strip=never -o "$out/production-final-symbols"
build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh -o "$out/compress-final"
for input in mixed text random source; do
 "$out/compress-baseline" "/tmp/meh-compression-audit/$input.input" "$out/compress-baseline.gz" > "$out/compress-baseline-$input.stdout" 2> "$out/compress-baseline-$input.stderr"
 "$out/compress-final" "/tmp/meh-compression-audit/$input.input" "$out/compress-final.gz" > "$out/compress-final-$input.stdout" 2> "$out/compress-final-$input.stderr"
 cmp "$out/compress-baseline.gz" "$out/compress-final.gz"
 gzip -cd "$out/compress-final.gz" > "$out/compress-decoded"
 cmp "$out/compress-decoded" "/tmp/meh-compression-audit/$input.input"
done
build "$out/coroutine/main.meh" --strip=never -o "$out/coroutine-final-symbols"
