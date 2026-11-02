#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/coro-loop-cache/performance-inplace
mkdir "$out/coroutine-timing"
unset MEH_LEAK MEH_CORO_STATS MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
unset MEH_ARENA MEH_ARENA_SIZE MEH_BACKEND MEH_ARM64_PIPELINE
cp "$root/bench/coro/meh/numeric_leaf.meh" "$out/coroutine-timing/input.meh"
shasum -a 256 "$out/builds/numeric_leaf-baseline" "$out/builds/numeric_leaf-direct" "$out/builds/numeric_leaf-candidate" "$out/builds/numeric_leaf-llvm" > "$out/coroutine-timing/programs.sha256"
printf 'sample\tfamily\tworkers\tvariant\telapsed_ns\tpeak_rss_bytes\twall_s\tuser_s\tsystem_s\taccounted_peak_rss_bytes\n' > "$out/coroutine-timing/samples.tsv"
for sample in $(seq 1 11); do
 variants=(baseline direct candidate llvm)
 order=()
 for ((offset=0; offset<4; offset++)); do order+=("${variants[$(((sample - 1 + offset) % 4))]}"); done
 for family in 0 1; do
  for workers in 1 2 4 10; do
   for variant in "${order[@]}"; do
    prefix="$out/coroutine-timing/$sample-$family-$workers-$variant"
    MEHPROCS=$workers BENCH_COUNT=16000000 BENCH_FAMILY=$family /usr/bin/time -l -o "$prefix.resources" "$out/builds/numeric_leaf-$variant" > "$prefix.stdout" 2> "$prefix.stderr"
    [[ ! -s $prefix.stderr ]]
    awk -v family="$family" '
     NR==1 {if($0!="numeric leaf " family " 16000000 -> 4") exit 1}
     NR==2 {if($1!="bench_time_ns" || $2!~/^[0-9]+$/ || $2<=0) exit 1}
     NR==3 {if($1!="bench_peak_rss_bytes" || $2!~/^[0-9]+$/ || $2<=0) exit 1}
     END {if(NR!=3) exit 1}
    ' "$prefix.stdout"
    elapsed=$(awk '$1=="bench_time_ns"{print $2}' "$prefix.stdout")
    peak=$(awk '$1=="bench_peak_rss_bytes"{print $2}' "$prefix.stdout")
    awk -v sample="$sample" -v family="$family" -v workers="$workers" -v variant="$variant" -v elapsed="$elapsed" -v peak="$peak" '
     $2=="real" {wall=$1; user=$3; sys=$5; seen++}
     $2=="maximum" && $3=="resident" {rss=$1; seen++}
     END {if(seen!=2 || rss<=0) exit 1; printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n",sample,family,workers,variant,elapsed,peak,wall,user,sys,rss}
    ' "$prefix.resources" >> "$out/coroutine-timing/samples.tsv"
   done
  done
 done
 echo "round $sample complete"
done
shasum -a 256 -c "$out/coroutine-timing/programs.sha256" > "$out/coroutine-timing/hash-validation"
cmp "$root/bench/coro/meh/numeric_leaf.meh" "$out/coroutine-timing/input.meh"
echo complete > "$out/coroutine-timing/DONE"
