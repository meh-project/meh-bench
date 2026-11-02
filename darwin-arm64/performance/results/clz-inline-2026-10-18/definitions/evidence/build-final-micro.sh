#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-clz-code-index-20261018
mkdir -p "$out/final-micro"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
for variant in baseline candidate; do
 compiler="$out/compiler-clz-only"; if [[ $variant == candidate ]]; then compiler="$out/fixpoint/third"; fi
 if ! MEH_CACHE_DIR="$out/cache-final-micro" MEH_ARM64_PIPELINE=neon "$compiler" build "$root/bench/darwin-arm64/clz_math.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/final-micro/$variant" > "$out/final-micro/$variant.build.log" 2>&1; then cat "$out/final-micro/$variant.build.log"; exit 1; fi
 echo "$variant built"
done
