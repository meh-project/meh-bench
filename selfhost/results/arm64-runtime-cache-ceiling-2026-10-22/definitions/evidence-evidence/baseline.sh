#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-cache-assets
compiler=$root/.bench-work/evidence/arm64-fresh-concat/compiler-pairs/builders/baseline
[[ -f $root/.bench-work/evidence/arm64-runtime-cache-ceiling/profile/DONE && ! -e $base/BASELINE-DONE ]]
for kind in asm c; do
 (( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 ))
 if bash "$base/reproduce.sh" "$compiler" baseline "$kind" > "$base/baseline-$kind-driver.log" 2>&1; then
  printf '%s unexpectedly passed; inspect evidence before asserting a defect\n' "$kind" >&2
  exit 1
 fi
 [[ -f $base/baseline-$kind/FAILURE ]]
 grep -Fxq 'changed: expected 23, observed 17' "$base/baseline-$kind/FAILURE"
 grep -Fq 'up to date (cached)' "$base/baseline-$kind/changed.build.log"
done
touch "$base/BASELINE-DONE"
