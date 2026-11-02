#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon128-20261018
/opt/homebrew/opt/llvm/bin/clang -O2 "$out/kernel.c" "$out/match64.o" "$out/match128.o" "$out/match128u.o" -o "$out/kernel" > "$out/kernel.build.log" 2>&1
INPUT_FILTER='mixed.input|periodic-3.input' ROUNDS=75 RESULT=control ruby "$out/control.rb" > "$out/control.log" 2>&1
ruby "$out/kernel-measure.rb" > "$out/kernel.log" 2>&1
ruby "$out/report.rb" > "$out/report.log" 2>&1
/opt/homebrew/opt/llvm/bin/llvm-size -m "$out/baseline" "$out/c64" "$out/neon128" "$out/neon128u" > "$out/sizes.txt"
shasum -a 256 "$out/baseline" "$out/c64" "$out/neon128" "$out/neon128u" "$out/kernel" > "$out/programs.sha256"
echo 'focused kernels and paired summaries complete'
