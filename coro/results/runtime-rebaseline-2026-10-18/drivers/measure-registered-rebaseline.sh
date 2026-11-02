#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-codegen-overhaul/coro-loop-cache
out="$work/registered-rebaseline"
[[ -s $out/PREPARED ]]
mkdir "$out/timing"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS MEH_CORO_TIMING_RATE MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT
unset MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE MEH_STACK_SIZE MEH_STACK_LIMIT MEH_BACKEND MEH_ARM64_PIPELINE
printf 'sample\tfixture\ttasks\tworkers\tvariant\telapsed_ns\tpeak_rss_bytes\n' > "$out/timing/samples.tsv"
timeout_bin=$(command -v gtimeout || command -v timeout)
for sample in $(seq 1 11); do
 variants=(baseline candidate llvm)
 order=()
 for ((offset=0; offset<3; offset++)); do order+=("${variants[$(((sample-1+offset)%3))]}"); done
 for fixture in fanout spawnwarm; do
  for tasks in 1000 10000 100000; do
   for workers in 1 2 4 10; do
    for variant in "${order[@]}"; do
     prefix="$out/timing/$sample-$fixture-$tasks-$workers-$variant"
     if ! MEHPROCS=$workers BENCH_TASKS=$tasks "$timeout_bin" -k 5 60 "$out/builds/$fixture-$variant" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1; fi
     [[ ! -s $prefix.stderr ]]
     if ! awk -v sample="$sample" -v fixture="$fixture" -v tasks="$tasks" -v workers="$workers" -v variant="$variant" '
      NR==1 {if($1!=fixture || $2!=tasks || $3!="->" || $4!=tasks) exit 1
       if(fixture=="fanout" && NF!=4) exit 1
       if(fixture=="spawnwarm" && (NF!=6 || $5!="workers" || $6!~/^[0-9]+$/ || $6<1 || $6>workers || (workers>1 && $6<2))) exit 1}
      NR==2 {if(NF!=2 || $1!="bench_time_ns" || $2!~/^[0-9]+$/ || $2<=0) exit 1; elapsed=$2}
      NR==3 {if(NF!=2 || $1!="bench_peak_rss_bytes" || $2!~/^[0-9]+$/ || $2<=0) exit 1; rss=$2}
      END {if(NR!=3) exit 1; printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n",sample,fixture,tasks,workers,variant,elapsed,rss}
     ' "$prefix.stdout" >> "$out/timing/samples.tsv"; then
      echo "invalid registered benchmark output: $prefix.stdout" >&2
      cat "$prefix.stdout" >&2; exit 1
     fi
    done
   done
  done
 done
 echo "registered round $sample complete"
done
shasum -a 256 -c "$out/programs.sha256" > "$out/timing/program-validation"
shasum -a 256 -c "$out/builders.sha256" > "$out/timing/builder-validation"
shasum -a 256 -c "$out/inputs.sha256" > "$out/timing/input-validation"
(cd "$out"; shasum -a 256 -c "$out/stdlib-after.sha256") > "$out/timing/stdlib-validation"
echo complete > "$out/timing/DONE"
