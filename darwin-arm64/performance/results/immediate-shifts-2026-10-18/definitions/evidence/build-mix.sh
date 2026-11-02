#!/bin/bash
set -euo pipefail
out=/tmp/meh-arm64-shifts-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon
for variant in baseline candidate llvm; do
 compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
 backend=''
 if [[ $variant == candidate || $variant == llvm ]]; then compiler="$out/third"; fi
 if [[ $variant == llvm ]]; then backend=llvm; fi
 export MEH_CACHE_DIR="$out/app-cache-$variant" MEH_BACKEND=$backend
 if ! "$compiler" build "$out/fixtures/mix/main.meh" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/coroutines/mix-$variant" > "$out/coroutines/mix-$variant.build.log" 2>&1; then cat "$out/coroutines/mix-$variant.build.log"; exit 1; fi
 if ! MEHPROCS=4 MEH_LEAK=1 "$out/coroutines/mix-$variant" > "$out/coroutines/mix-$variant.check.log" 2>&1; then cat "$out/coroutines/mix-$variant.check.log"; exit 1; fi
done
