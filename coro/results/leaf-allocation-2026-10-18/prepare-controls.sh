#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/coro-leaf
for variant in baseline candidate; do
 compiler="$out/mehc"
 if [[ $variant == baseline ]]; then compiler=/tmp/meh-codegen-overhaul/raw5-current/fixpoint/third; fi
 MEH_CACHE_DIR="$out/control-cache" MEH_BACKEND= MEH_ARM64_PIPELINE=neon "$compiler" build "$root/bench/coro/meh/spawnwarm.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/controls/spawnwarm-$variant" > "$out/controls/spawnwarm-$variant.log" 2>&1 || { cat "$out/controls/spawnwarm-$variant.log" >&2; exit 1; }
done
for fixture in fanout spawnwarm; do
 for variant in baseline candidate; do
  for procs in 1 2 4 10; do
   MEHPROCS=$procs BENCH_TASKS=1000 MEH_LEAK=1 "$out/controls/$fixture-$variant" > "$out/controls/$fixture-$variant-$procs.stdout" 2> "$out/controls/$fixture-$variant-$procs.stderr"
   rg -q '^meh leak report: 0 object\(s\) never freed \(0 bytes total\)$' "$out/controls/$fixture-$variant-$procs.stderr"
  done
 done
done
echo '16 control fixture executions pass with zero leaks'
