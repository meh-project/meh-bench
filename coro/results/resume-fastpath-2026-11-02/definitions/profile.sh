#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-resume-fastpath"
mkdir -p "$work/profiles"
for repeat in 1 2 3 4 5; do
 order='control candidate'; if ((repeat % 2 == 0)); then order='candidate control'; fi
 for variant in $order; do
  log="$work/profiles/$variant-$repeat"
  MEHPROCS=1 "$work/bin/$variant-pingpong" > "$log.stdout" 2> "$log.stderr" &
  pid=$!
  /usr/bin/sample "$pid" 1 1 -mayDie -file "$log.sample.txt" > "$log.sample.log" 2>&1
  wait "$pid"
 done
done
