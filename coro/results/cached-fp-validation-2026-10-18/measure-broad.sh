#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/coro-loop-cache/broad-validation
mkdir "$out/measure"
unset MEH_LEAK MEH_CORO_STATS MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
fixtures=(hot_loop float_math string_scan interface_dispatch numeric_arrays numeric_maps numeric_calls parse_records syntax_tool)
printf 'fixture\tbackend\tsample\tbatch_count\tstatus\twall_s_per_run\tuser_s_per_run\tsystem_s_per_run\tmaxrss_bytes\n' > "$out/measure/timings.tsv"
for sample in $(seq 1 7); do
 order=(baseline candidate llvm)
 if (( sample % 3 == 2 )); then order=(candidate llvm baseline); fi
 if (( sample % 3 == 0 )); then order=(llvm baseline candidate); fi
 for fixture in "${fixtures[@]}"; do
  for variant in "${order[@]}"; do
   prefix="$out/measure/$sample-$fixture-$variant"
   /usr/bin/time -l -o "$prefix.resources" bash -c 'set -e; for ((repeat=0;repeat<5;repeat++)); do "$1" > "$2.$repeat.stdout"; done' _ "$out/builds/$fixture-$variant" "$prefix" 2> "$prefix.stderr"
   [[ ! -s $prefix.stderr ]]
   for repeat in 0 1 2 3 4; do cmp "$out/inputs/$fixture.expected" "$prefix.$repeat.stdout"; done
   awk -v fixture="$fixture" -v variant="$variant" -v sample="$sample" '
    $2=="real" {wall=$1; user=$3; system_s=$5; seen++}
    $2=="maximum" && $3=="resident" {rss=$1; seen++}
    END {if(seen!=2 || rss<=0) exit 1; printf "%s\t%s\t%s\t5\t0\t%.6f\t%.6f\t%.6f\t%s\n",fixture,variant,sample,wall/5,user/5,system_s/5,rss}
   ' "$prefix.resources" >> "$out/measure/timings.tsv"
  done
 done
 echo "general round $sample complete"
done
awk -v fixtures="${fixtures[*]}" -v backends='baseline candidate llvm' -v samples=7 -v batches=5 -f "$root/bench/darwin-arm64/performance/medians.awk" "$out/measure/timings.tsv" > "$out/measure/medians.tsv"
shasum -a 256 -c "$out/programs.sha256" > "$out/measure/hash-validation"
echo complete > "$out/measure/DONE"
