#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/coro-leaf
root=/Users/orb/src/meh
for variant in baseline candidate; do
 compiler="$out/mehc"
 if [[ $variant == baseline ]]; then compiler=/tmp/meh-codegen-overhaul/raw5-current/fixpoint/third; fi
 MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$out/object-cache" "$compiler" build "$root/bench/coro/meh/fanout.meh" --stdlib "$root/stdlib" -Obalanced --force -o "$out/controls/fanout-$variant.o" > "$out/controls/fanout-$variant.object.log" 2>&1
 /opt/homebrew/opt/llvm/bin/llvm-objdump -dr --no-show-raw-insn "$out/controls/fanout-$variant.o" > "$out/controls/fanout-$variant.disassembly"
done
