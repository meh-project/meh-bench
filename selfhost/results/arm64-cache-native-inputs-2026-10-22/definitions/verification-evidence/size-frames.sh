#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-cache-assets
objdump=/opt/homebrew/opt/llvm/bin/llvm-objdump
shasum -a 256 "$0" "$objdump" /usr/bin/size > "$base/size-inputs.sha256"
for role in baseline fixed; do
 producer=$root/.bench-work/evidence/arm64-fresh-concat/compiler-pairs/builders/baseline
 [[ $role != fixed ]] || producer=$base/mehc
 shasum -a 256 "$producer" >> "$base/size-inputs.sha256"
 /usr/bin/size -m "$producer" > "$base/$role-sections.txt"
 "$objdump" --disassemble --disassemble-symbols=_buildItems --no-show-raw-insn "$producer" > "$base/$role-buildItems.asm"
 rg -q '<_buildItems>:' "$base/$role-buildItems.asm"
done
shasum -a 256 -c "$base/size-inputs.sha256" > "$base/size-inputs-after"
