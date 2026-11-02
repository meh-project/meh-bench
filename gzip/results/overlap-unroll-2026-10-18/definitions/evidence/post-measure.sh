#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-gzip-overlap-flush-20261018
RESULT=flush-check ROUNDS=255 VARIANTS='baseline flush' INPUT_FILTER='plrabn12' \
	ruby "$out/measure.rb" > "$out/flush-check.log" 2>&1
for pair in baseline:a overlap:b flush:c; do
	variant=${pair%:*}; label=${pair#*:}
	mkdir -p "$out/equal/$label"
	ln "$out/$variant/compress" "$out/equal/$label/compress"
done
RESULT=equal-paths ROUNDS=51 VARIANTS='baseline overlap' EQUAL_PATHS=1 INPUT_FILTER='periodic-1' \
	ruby "$out/measure.rb" > "$out/equal-paths.log" 2>&1
