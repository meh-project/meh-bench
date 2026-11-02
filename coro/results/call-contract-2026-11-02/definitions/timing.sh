#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-call-contract"
bash "$work/collect.sh"
ruby "$work/compare.rb" "$work" > "$work/comparison.tsv"
configs=$(ruby "$work/regressions.rb" "$work")
printf '%s\n' "$configs" > "$work/regression-configs.txt"
if [[ -n $configs ]]; then
 PAIR_COUNT=21 CONFIGS="$configs" VARIANTS=control,candidate ruby "$work/measure.rb" "$work/bin" control candidate "$work/regressions" > "$work/regressions.log"
fi
bash "$work/profile.sh" > "$work/logs/profile.log" 2>&1
ruby "$work/profile-summary.rb" "$work" > "$work/profile-summary.tsv"
shasum -a 256 -c "$work/binaries.sha256" > "$work/binaries.profile-after.log"
shasum -a 256 -c "$work/providers.sha256" > "$work/providers.profile-after.log"
shasum -a 256 -c "$work/sources.sha256" > "$work/sources.profile-after.log"
shasum -a 256 -c "$work/compilers.sha256" > "$work/compilers.profile-after.log"
