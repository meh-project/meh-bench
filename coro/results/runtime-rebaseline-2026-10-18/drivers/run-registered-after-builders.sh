#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/coro-loop-cache
comparison="$work/compiler-builders-neon-independent"
IFS= read -r pid < "$comparison/process-identity"
started=$(sed -n '2p' "$comparison/process-identity")
[[ $pid =~ ^[0-9]+$ && -n $started ]]
echo "waiting for compiler comparison PID $pid, started $started"
while current=$(ps -p "$pid" -o lstart= 2>/dev/null) && [[ $current == "$started" ]]; do sleep 10; done
[[ -s $comparison/DONE && -s $comparison/medians.tsv && -s $comparison/tool-validation ]]
cmp "$comparison/sources.sha256" "$comparison/sources-after.sha256"
awk -F '\t' 'NR==1{next} $1=="cold"{cold++} $1=="warm"{warm++; seen[$3]++}
 END{if(NR!=17 || cold!=2 || warm!=14 || seen["baseline"]!=7 || seen["candidate"]!=7) exit 1}' "$comparison/samples.tsv"
shasum -a 256 -c "$comparison/builders.sha256" > "$comparison/builder-validation-before-coroutines"
echo 'compiler comparison complete and validated; starting coroutine preparation'
bash "$work/prepare-registered-rebaseline.sh"
bash "$work/measure-registered-rebaseline.sh"
out="$work/registered-rebaseline"
mkdir "$out/stats-diagnostics"
timeout_bin=$(command -v gtimeout || command -v timeout)
unset MEH_LEAK MEH_CORO_STATS MEH_CORO_TIMING_RATE MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT
unset MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE MEH_STACK_SIZE MEH_STACK_LIMIT
for fixture in fanout spawnwarm; do
 for workers in 1 2 4 10; do
  prefix="$out/stats-diagnostics/$fixture-$workers"
  if ! MEHPROCS=$workers BENCH_TASKS=100000 MEH_CORO_STATS=1 "$timeout_bin" -k 5 60 "$out/builds/$fixture-candidate" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1; fi
  [[ $(wc -l < "$prefix.stderr") -eq 1 ]]
  rg -q '^meh coro stats:' "$prefix.stderr"
 done
done
echo 'ordinary registered timing and separate existing-stat diagnostics complete'
bash "$root/bench/coro/lock-profile.sh" "$out/builders/candidate" "$out/stdlib" "$work/lock-diagnostics-current"
echo 'registered rebaseline and separate metadata-lock diagnostics complete'
