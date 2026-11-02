#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/coro-leaf
mkdir "$out/control-confirmation"
unset MEH_LEAK MEH_CORO_STATS MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
unset MEH_ARENA MEH_ARENA_SIZE MEH_BACKEND MEH_ARM64_PIPELINE
printf 'sample\tfixture\ttasks\tworkers\tvariant\telapsed_ns\tpeak_rss_bytes\n' > "$out/control-confirmation/samples.tsv"
shasum -a 256 "$out/controls/"*-baseline "$out/controls/"*-candidate > "$out/control-confirmation/programs.sha256"
for sample in $(seq 1 15); do
 order=(baseline candidate)
 if (( sample % 2 == 0 )); then order=(candidate baseline); fi
 for fixture in fanout spawnwarm; do
  for tasks in 10000 100000; do
   for workers in 1 2 4 10; do
    for variant in "${order[@]}"; do
     prefix="$out/control-confirmation/$sample-$fixture-$tasks-$workers-$variant"
     MEHPROCS=$workers BENCH_TASKS=$tasks "$out/controls/$fixture-$variant" > "$prefix.stdout" 2> "$prefix.stderr"
     [[ ! -s $prefix.stderr ]]
     awk -v sample="$sample" -v fixture="$fixture" -v tasks="$tasks" -v workers="$workers" -v variant="$variant" '
      NR==1 {if($1!=fixture || $2!=tasks || $3!="->" || $4!=tasks) exit 1}
      NR==2 {if($1!="bench_time_ns" || $2!~/^[0-9]+$/ || $2<=0) exit 1; elapsed=$2}
      NR==3 {if($1!="bench_peak_rss_bytes" || $2!~/^[0-9]+$/ || $2<=0) exit 1; rss=$2}
      END {if(NR!=3) exit 1; printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n",sample,fixture,tasks,workers,variant,elapsed,rss}
     ' "$prefix.stdout" >> "$out/control-confirmation/samples.tsv"
    done
   done
  done
 done
 echo "control round $sample complete"
done
shasum -a 256 -c "$out/control-confirmation/programs.sha256" > "$out/control-confirmation/hash-validation"
echo complete > "$out/control-confirmation/DONE"
