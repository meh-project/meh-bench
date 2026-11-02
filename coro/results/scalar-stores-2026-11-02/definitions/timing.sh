#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-scalar-stores"
bash "$work/collect.sh"
ruby "$work/compare.rb" "$work" > "$work/comparison.tsv"
configs=$(ruby "$work/regressions.rb" "$work")
printf '%s\n' "$configs" > "$work/regression-configs.txt"
if [[ -n $configs ]]; then
 PAIR_COUNT=21 CONFIGS="$configs" VARIANTS=control,candidate ruby "$work/measure.rb" "$work/bin" control candidate "$work/regressions" > "$work/regressions.log"
fi
