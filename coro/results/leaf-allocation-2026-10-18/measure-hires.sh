#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/coro-leaf
mkdir "$out/timing-hires"
unset MEH_LEAK MEH_CORO_STATS MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
unset MEH_ARENA MEH_ARENA_SIZE MEH_BACKEND MEH_ARM64_PIPELINE
cp "$root/bench/coro/meh/numeric_leaf.meh" "$out/timing-hires/input.meh"
shasum -a 256 "$out/numeric-baseline" "$out/numeric-candidate" "$out/numeric-llvm" > "$out/timing-hires/programs.sha256"
printf 'sample\tfamily\tworkers\tvariant\telapsed_ns\tpeak_rss_bytes\twall_s\tuser_s\tsystem_s\taccounted_peak_rss_bytes\n' > "$out/timing-hires/samples.tsv"
for sample in $(seq 1 11); do
 order=(baseline candidate llvm)
 if (( sample % 3 == 2 )); then order=(candidate llvm baseline); fi
 if (( sample % 3 == 0 )); then order=(llvm baseline candidate); fi
 for family in 0 1; do
  for workers in 1 2 4 10; do
   for variant in "${order[@]}"; do
    prefix="$out/timing-hires/$sample-$family-$workers-$variant"
    MEHPROCS=$workers BENCH_COUNT=16000000 BENCH_FAMILY=$family /usr/bin/time -l -o "$prefix.resources" "$out/numeric-$variant" > "$prefix.stdout" 2> "$prefix.stderr"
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
    ' "$prefix.resources" >> "$out/timing-hires/samples.tsv"
   done
  done
 done
 echo "round $sample complete"
done
shasum -a 256 -c "$out/timing-hires/programs.sha256" > "$out/timing-hires/hash-validation"
cmp "$root/bench/coro/meh/numeric_leaf.meh" "$out/timing-hires/input.meh"
echo complete > "$out/timing-hires/DONE"
