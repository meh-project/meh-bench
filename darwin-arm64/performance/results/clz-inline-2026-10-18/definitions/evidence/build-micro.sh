#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-clz-code-index-20261018
mkdir -p "$out/micro"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
for variant in baseline candidate; do
 compiler="$out/compiler-clz-only"; if [[ $variant == candidate ]]; then compiler="$out/compiler"; fi
 if ! MEH_CACHE_DIR="$out/cache-micro" MEH_ARM64_PIPELINE=neon "$compiler" build "$root/bench/darwin-arm64/clz_math.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/micro/$variant" > "$out/micro/$variant.build.log" 2>&1; then cat "$out/micro/$variant.build.log"; exit 1; fi
 echo "$variant built"
done
