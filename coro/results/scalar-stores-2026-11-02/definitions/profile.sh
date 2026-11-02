#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-scalar-stores"
mkdir -p "$work/profiles"
for ((repeat=${PROFILE_FIRST:-1}; repeat<=${PROFILE_LAST:-5}; repeat++)); do
 order='control candidate'; if ((repeat % 2 == 0)); then order='candidate control'; fi
 for variant in $order; do
  log="$work/profiles/$variant-$repeat"
  MEHPROCS=1 "$work/bin/$variant-pingpong" > "$log.stdout" 2> "$log.stderr" &
  pid=$!
  /usr/bin/sample "$pid" 1 1 -mayDie -file "$log.sample.txt" > "$log.sample.log" 2>&1
  wait "$pid"
 done
done
