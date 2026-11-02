#!/bin/bash
set -euo pipefail
out=/tmp/meh-arm64-shifts-20261018
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_BACKEND_OBJECT_ONLY=1
for variant in baseline candidate; do
 compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
 if [[ $variant == candidate ]]; then compiler="$out/third"; fi
 export MEH_CACHE_DIR="$out/app-cache-$variant"
 if ! "$compiler" build "$out/fixtures/mix/main.meh" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/mix-$variant.o" > "$out/mix-$variant.object.log" 2>&1; then cat "$out/mix-$variant.object.log"; exit 1; fi
 /opt/homebrew/opt/llvm/bin/llvm-objdump -dr "$out/mix-$variant.o" > "$out/mix-$variant.disassembly"
done
