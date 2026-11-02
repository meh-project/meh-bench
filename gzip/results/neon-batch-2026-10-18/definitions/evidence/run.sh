#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon-batch-20261018
cc=/opt/homebrew/opt/llvm/bin/clang
"$cc" --version > "$out/clang-version.txt"
flags=(-O2 -std=c11 -fno-vectorize -fno-slp-vectorize)
"$cc" "${flags[@]}" -DMATCH_NEON=0 -DdfdeflateMatchLenRaw=match64 -c /tmp/meh-gzip-neon128-20261018/match_wide.c -o "$out/c64.o"
"$cc" "${flags[@]}" -DUSE_NEON=0 -DPREFIX_GATE=1 -DMATCH_NAME=match64batch -c "$out/match_batch.c" -o "$out/wordbatch.o"
"$cc" "${flags[@]}" -DUSE_NEON=1 -DPREFIX_GATE=0 -DMATCH_NAME=match128batch -c "$out/match_batch.c" -o "$out/neonbatch.o"
"$cc" "${flags[@]}" -DUSE_NEON=1 -DPREFIX_GATE=1 -DMATCH_NAME=match128prefix -c "$out/match_batch.c" -o "$out/neonprefix.o"
objects=("$out/c64.o" "$out/wordbatch.o" "$out/neonbatch.o" "$out/neonprefix.o")
"$cc" -O2 "$out/check.c" /Users/orb/src/meh/tests/gzip/guard.c "${objects[@]}" -o "$out/check"
"$out/check" > "$out/check.log" 2>&1
"$cc" -O2 "$out/kernel.c" "${objects[@]}" -o "$out/kernel"
for name in c64 wordbatch neonbatch neonprefix; do
 /opt/homebrew/opt/llvm/bin/llvm-objdump -d "$out/$name.o" > "$out/$name.disassembly"
done
ruby "$out/kernel-measure.rb" > "$out/kernel.log" 2>&1
cat "$out/check.log" "$out/kernel.log"
