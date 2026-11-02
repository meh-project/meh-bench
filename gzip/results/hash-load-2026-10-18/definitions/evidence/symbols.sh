#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-words-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon
for variant in baseline shared values; do
 cp "$out/tokens-$variant.meh" "$out/stdlib/deflate/tokens.meh"
 export MEH_CACHE_DIR="$out/cache-$variant"
 if ! /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build /Users/orb/src/meh/bench/gzip/compare/meh/compress.meh --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --strip never --force -o "$out/$variant-symbols" > "$out/$variant-symbols.build.log" 2>&1; then cat "$out/$variant-symbols.build.log"; exit 1; fi
 /opt/homebrew/opt/llvm/bin/llvm-objdump --disassemble-symbols=_mehfn.deflate.dfdeflateMatchInsertRange "$out/$variant-symbols" > "$out/$variant-range.disassembly"
done
