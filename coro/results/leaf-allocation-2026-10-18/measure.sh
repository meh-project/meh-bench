#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/coro-leaf
mkdir "$out/timing"
unset MEH_LEAK MEH_CORO_STATS MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
unset MEH_ARENA MEH_ARENA_SIZE MEH_BACKEND MEH_ARM64_PIPELINE
printf 'sample\tfamily\tworkers\tvariant\twall_s\tuser_s\tsystem_s\tpeak_rss_bytes\n' > "$out/timing/samples.tsv"
shasum -a 256 "$out/numeric-baseline" "$out/numeric-candidate" "$out/numeric-llvm" > "$out/timing/programs.sha256"
for sample in $(seq 1 11); do
 order=(baseline candidate llvm)
 if (( sample % 3 == 2 )); then order=(candidate llvm baseline); fi
 if (( sample % 3 == 0 )); then order=(llvm baseline candidate); fi
 for family in 0 1; do
  for workers in 1 2 4 10; do
   for variant in "${order[@]}"; do
    prefix="$out/timing/$sample-$family-$workers-$variant"
    MEHPROCS=$workers BENCH_COUNT=8000000 BENCH_FAMILY=$family /usr/bin/time -l -o "$prefix.resources" "$out/numeric-$variant" > "$prefix.stdout" 2> "$prefix.stderr"
    [[ ! -s $prefix.stderr ]]
    [[ $(cat "$prefix.stdout") == "numeric leaf $family 8000000 -> 4" ]]
    awk -v sample="$sample" -v family="$family" -v workers="$workers" -v variant="$variant" '
     $2=="real" {wall=$1; user=$3; sys=$5; seen++}
     $2=="maximum" && $3=="resident" {rss=$1; seen++}
     END {if(seen!=2 || rss<=0) exit 1; printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n",sample,family,workers,variant,wall,user,sys,rss}
    ' "$prefix.resources" >> "$out/timing/samples.tsv"
   done
  done
 done
 echo "round $sample complete"
done
shasum -a 256 -c "$out/timing/programs.sha256" > "$out/timing/hash-validation"
echo complete > "$out/timing/DONE"
