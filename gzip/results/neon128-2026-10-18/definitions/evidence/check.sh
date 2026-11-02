#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon128-20261018
cc=/opt/homebrew/opt/llvm/bin/clang
"$cc" --version > "$out/clang-version.txt"
"$cc" -O2 -std=c11 -DMATCH_NEON=0 -DdfdeflateMatchLenRaw=match64 -c "$out/match_wide.c" -o "$out/match64.o"
"$cc" -O2 -std=c11 -DMATCH_NEON=1 -DdfdeflateMatchLenRaw=match128 -c "$out/match_wide.c" -o "$out/match128.o"
"$cc" -O2 "$out/check.c" /Users/orb/src/meh/tests/gzip/guard.c "$out/match64.o" "$out/match128.o" -o "$out/check"
"$out/check"
objdump=/opt/homebrew/opt/llvm/bin/llvm-objdump
"$objdump" -d "$out/match64.o" > "$out/match64.disassembly"
"$objdump" -d "$out/match128.o" > "$out/match128.disassembly"
