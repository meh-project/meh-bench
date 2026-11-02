#!/usr/bin/env bash
set -euo pipefail
base=/Users/orb/src/meh/.bench-work/evidence/arm64-fresh-concat
[[ -f $base/memory/DONE ]] || exit 1
tool=/opt/homebrew/opt/llvm/bin/llvm-objdump
shasum -a 256 "$base/capture-frames.sh" "$tool" "$base/compiler-pairs/builders/baseline" "$base/compiler-pairs/builders/candidate" > "$base/memory/frame-inputs.sha256"
for role in baseline candidate; do
 "$tool" --no-show-raw-insn --disassemble-symbols=_buildDarwinArm64,_arm64EmitStatementSequence,_arm64PrivateStringUse "$base/compiler-pairs/builders/$role" > "$base/memory/$role/compiler-entry-frames.asm"
done
shasum -a 256 -c "$base/memory/frame-inputs.sha256" > "$base/memory/frame-inputs-after"
