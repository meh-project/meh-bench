#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-codegen-overhaul/coro-loop-cache/performance-inplace
compiler="$work/builders/candidate"
if ! MEH_BACKEND_OBJECT_ONLY=1 MEH_BACKEND= MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$work/cache" \
	"$compiler" build "$work/inputs/numeric_leaf.meh" --stdlib /Users/orb/src/meh/stdlib -Obalanced --force -o "$work/candidate.o" > "$work/object.log" 2>&1; then
	cat "$work/object.log" >&2; exit 1
fi
objdump=$(sh /Users/orb/src/meh/scripts/llvm-tool.sh llvm-objdump)
"$objdump" -d --no-show-raw-insn "$work/candidate.o" > "$work/candidate.object.disassembly"
awk '$2=="<_NumericLeafFloat>:" {copying=1;print;next} copying && $2~/^<_/ {exit} copying {print}' "$work/candidate.object.disassembly" > "$work/candidate-NumericLeafFloat.object.disassembly"
if ! rg -q 'fadd[[:space:]]+d16, d16, d17' "$work/candidate-NumericLeafFloat.object.disassembly" ||
	! rg -q 'fadd[[:space:]]+d17, d17, d1' "$work/candidate-NumericLeafFloat.object.disassembly"; then
	cat "$work/candidate-NumericLeafFloat.object.disassembly" >&2
	echo 'in-place FP path was not emitted' >&2; exit 1
fi
printf 'in-place updates present in the emitted loop\n' > "$work/ASSEMBLY-VERIFIED"
