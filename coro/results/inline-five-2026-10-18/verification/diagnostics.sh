#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-codegen-overhaul/raw5-current
out="$work/diagnostics"
mkdir "$out"
timeout_bin=$(command -v gtimeout || command -v timeout)
for fixture in fanout spawnwarm; do
 for procs in 1 2 4 10; do
  for variant in baseline final; do
   label="$out/$fixture-$procs-$variant"
   if ! MEHPROCS="$procs" BENCH_TASKS=100000 MEH_CORO_STATS=1 MEH_LEAK=0 "$timeout_bin" -k 5 60 \
    "$work/performance/builds/$fixture-$variant" > "$label.stdout" 2> "$label.stderr"; then cat "$label.stdout" "$label.stderr" >&2; exit 1; fi
   rg -q "^$fixture 100000 -> 100000" "$label.stdout"
   if [[ $fixture == spawnwarm ]]; then
    if [[ $variant == baseline ]]; then rg -q 'spawn_direct=0 spawn_packed=100000' "$label.stderr";
    else rg -q 'spawn_direct=100000 spawn_packed=0' "$label.stderr"; fi
   fi
  done
 done
done
printf 'sixteen separate diagnostic runs passed; spawnwarm changes100000 packed spawns to100000 direct spawns\n' > "$out/DONE"
