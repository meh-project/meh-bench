#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-coro-scalar-inline-20261018
objdump=$(sh "$root/scripts/llvm-tool.sh" llvm-objdump)
for variant in baseline candidate; do
 compiler=/tmp/meh-correctness-global-isolation/sdk/bin/mehc
 if [[ $variant == candidate ]]; then compiler="$out/fixpoint/third"; fi
 if [[ ${SKIP_BUILD:-0} != 1 ]]; then
  MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-final" "$compiler" build "$root/bench/coro/meh/scalar_leaf.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/final/$variant-kernel.o" > "$out/final/$variant-kernel.build.log" 2>&1
 fi
 "$objdump" -dr "$out/final/$variant-kernel.o" > "$out/final/$variant-kernel-all.s"
 awk '$2=="<_ScalarLoop>:" {copying=1; print; next} copying && $2 ~ /^<_/ {exit} copying {print}' "$out/final/$variant-kernel-all.s" > "$out/final/$variant-kernel.s"
 rg -q '<_ScalarLoop>:' "$out/final/$variant-kernel.s"
done
rg -q '(bl|b)[[:space:]]+.*<_ScalarStep>' "$out/final/baseline-kernel.s"
if rg -q '(bl|b)[[:space:]]+.*<_ScalarStep>' "$out/final/candidate-kernel.s"; then echo 'candidate retained ScalarStep call' >&2; exit 1; fi
rg -q '[[:space:]]smulh[[:space:]]' "$out/final/candidate-kernel.s"
echo 'kernel helper call removed; literal-divisor multiplication sequence present'
