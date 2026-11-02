#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-resume-fastpath"
mkdir -p "$work/negative"
for variant in control candidate llvm; do
 for fixture in waitgroup_negative_add waitgroup_negative_done; do
  log="$work/negative/$variant-$fixture"
  RESUME_VARIANT=$variant MEH_CACHE_DIR="$work/cache-$variant" "$work/compiler" build "$PWD/tests/concurrency/$fixture.meh" -Obalanced --strip never --force -o "$log.bin" > "$log.build.log" 2>&1 || { cat "$log.build.log"; exit 1; }
  status=0
  MEHPROCS=4 perl -e 'alarm 15; exec @ARGV' "$log.bin" > "$log.out" 2>&1 || status=$?
  if [[ $status == 0 || $status == 142 ]]; then cat "$log.out"; exit 1; fi
  if ! grep -q 'waitgroup' "$log.out"; then cat "$log.out"; exit 1; fi
  echo "passed $variant $fixture (exit $status)"
 done
done
