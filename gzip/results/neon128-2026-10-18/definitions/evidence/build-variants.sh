#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon128-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon
for variant in c64 neon128; do
 export MEH_CACHE_DIR="$out/cache-${variant}n"
 mode=0; if [[ $variant == neon128 ]]; then mode=1; fi
 ruby "$out/switch.rb" "$mode"
 cp "$out/stdlib/deflate/match_wide.c" "$out/$variant.c"
 if ! /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/$variant" > "$out/$variant.build.log" 2>&1; then cat "$out/$variant.build.log"; exit 1; fi
 echo "$variant built"
done
