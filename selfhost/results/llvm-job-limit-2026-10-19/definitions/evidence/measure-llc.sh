#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261019
work=$base/llvm-job-limit
fixtures=$work/llc-fixtures
out=$work/llc-pairs
seed=$base/llvm-ir-fragments/validation/bin/mehc
[[ -f $work/PROFILED && -f $fixtures/PREPARED && ! -e $out ]]
mkdir "$out" "$out/objects"
cd "$root"
shasum -a 256 -c "$fixtures/fixtures.sha256" > "$out/fixture-check-before"
shasum -a 256 -c "$fixtures/preparation-tools.sha256" > "$out/input-check-before"
shasum -a 256 "$seed" "$0" > "$out/tools.sha256"
printf 'isolated llc-stage costs using ten captured producer bitcode shards and exact argv; same direct driver/helper in both configurations, default unbounded vs MEH_LLVM_JOBS=4; balanced generic direct driver; initial observations separate, fifteen alternating warm pairs; filesystem caches retained; no opt/partition/frontend/link inside timings; not whole-build/compiler-RSS/heap evidence; output object hashes must repeat exactly; time-l reported maxRSS is not subtree RSS\n' > "$out/policy"
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_LLVM_JOBS MEH_LLVM_SHARDS
if ! MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache" "$seed" build "$fixtures/driver-source" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/driver" > "$out/build.log" 2>&1; then
 tail -n 65 "$out/build.log" >&2; exit 1
fi
shasum -a 256 "$out/driver" >> "$out/tools.sha256"
printf 'state\tsample\tjobs\twall_s\tuser_s\tsystem_s\treported_maxrss_bytes\n' > "$out/samples.tsv"
run() {
 local state=$1 sample=$2 jobs=$3 prefix=$out/$1-$2-$3
 printf '%s %s %s\n' "$state" "$sample" "$jobs" > "$out/stage"
 if [[ $jobs == default ]]; then
  if ! env -u MEH_LLVM_JOBS /usr/bin/time -l -o "$prefix.resources" "$out/driver" "$out/objects" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stderr" >&2; return 1; fi
 else
  if ! MEH_LLVM_JOBS=4 /usr/bin/time -l -o "$prefix.resources" "$out/driver" "$out/objects" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stderr" >&2; return 1; fi
 fi
 [[ ! -s $prefix.stdout && ! -s $prefix.stderr ]]
 (cd "$out/objects" && shasum -a 256 *.o) > "$prefix.objects.sha256"
 [[ $(wc -l < "$prefix.objects.sha256" | tr -d ' ') == 10 ]]
 if [[ $state == initial && $jobs == default ]]; then cp "$prefix.objects.sha256" "$out/golden.sha256"; fi
 cmp "$out/golden.sha256" "$prefix.objects.sha256"
 awk -v state="$state" -v sample="$sample" -v jobs="$jobs" '
  $2=="real" {wall=$1;user=$3;system_s=$5;seen++}
  $2=="maximum" && $3=="resident" {rss=$1;seen++}
  END {if(seen!=2 || rss<=0) exit 1; printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n",state,sample,jobs,wall,user,system_s,rss}
 ' "$prefix.resources" >> "$out/samples.tsv"
}
run initial 1 default
run initial 1 four
for ((sample=1; sample<=15; sample++)); do
 order=(default four)
 if (( sample % 2 == 0 )); then order=(four default); fi
 for jobs in "${order[@]}"; do run warm "$sample" "$jobs"; done
done
shasum -a 256 -c "$fixtures/fixtures.sha256" > "$out/fixture-check-after"
shasum -a 256 -c "$fixtures/preparation-tools.sha256" > "$out/input-check-after"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-check"
printf 'fifteen paired llc-stage observations pass exact object identity, fixture and tool guards; whole-build memory/semantic/self-host evidence remains separate\n' > "$out/DONE"
