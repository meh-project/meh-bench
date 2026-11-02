#!/bin/bash
set -euo pipefail
out=/tmp/meh-inflate-tables-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
for kind in baseline tables; do
 stdlib=/Users/orb/src/meh/stdlib
 if [[ $kind == tables ]]; then stdlib="$out/stdlib"; fi
 if ! "$compiler" build /Users/orb/src/meh/bench/gzip/compare/meh/decompress.meh --stdlib "$stdlib" --runtime full --static-runtime --static-stdlib -O2 --strip=never --force -o "$out/$kind-symbols" > "$out/$kind-symbols.build.log" 2>&1; then cat "$out/$kind-symbols.build.log"; exit 1; fi
done
