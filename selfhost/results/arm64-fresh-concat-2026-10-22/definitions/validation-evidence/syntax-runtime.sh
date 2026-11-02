#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-fresh-concat
prior=$main/.bench-work/evidence/arm64-local-list-stores/programmes
out=$base/syntax-runtime
[[ -f $base/programmes/DONE && -f $base/programmes-baseline/DONE && ! -e $out ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 50000000 < 3000000000 )) || exit 1
mkdir -p "$out"
export MEHPROCS=1 MEH_LLVM_SHARDS=1
unset MEH_LEAK MEH_MEMORY_STATS MEH_PROFILE MEH_TRACE_PHASES MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT
for role in baseline candidate llvm; do
 image=$base/programmes-baseline/syntax_tool/program
 [[ $role != candidate ]] || image=$base/programmes/syntax_tool/program
 [[ $role != llvm ]] || image=$prior/builds/syntax_tool/llvm/program
 ln "$image" "$out/$role"
done
clock=$(command -v gdate)
timeout_bin=$(command -v gtimeout)
shasum -a 256 "$base/syntax-runtime.sh" "$out/baseline" "$out/candidate" "$out/llvm" "$prior/inputs/syntax_tool.meh" "$prior/inputs/syntax_tool.expected" "$clock" "$timeout_bin" /usr/bin/time "$main/bench/darwin-arm64/performance/run.sh" > "$out/inputs.sha256"
uname -a > "$out/host"
sysctl -n machdep.cpu.brand_string >> "$out/host"
batches=5
: > "$out/expected"
for ((i=1;i<=batches;i++)); do cat "$prior/inputs/syntax_tool.expected" >> "$out/expected"; done
printf 'fixture\tbackend\tsample\tbatch_count\tstatus\twall_s_per_run\tuser_s_per_run\tsystem_s_per_run\tmaxrss_bytes\n' > "$out/timings.tsv"
for role in baseline candidate llvm; do
 gtimeout -k 5 30 "$out/$role" > "$out/$role.warm.stdout" 2> "$out/$role.warm.stderr"
 cmp "$prior/inputs/syntax_tool.expected" "$out/$role.warm.stdout"
 [[ ! -s $out/$role.warm.stderr ]] || exit 1
done
roles=(baseline candidate llvm)
for ((sample=1;sample<=7;sample++)); do
 for ((index=0;index<3;index++)); do
  role=${roles[(index+sample-1)%3]}
  cell=$out/$sample-$role
  mkdir "$cell"
  started=$("$clock" +%s%N)
  "$timeout_bin" -k 5 30 /usr/bin/time -l /bin/sh -c '
   executable=$1; stdout_file=$2; stderr_file=$3; status_file=$4; count=$5
   i=1
   while [ "$i" -le "$count" ]; do
    "$executable" >> "$stdout_file" 2>> "$stderr_file"
    status=$?
    printf "%s\n" "$status" >> "$status_file"
    if [ "$status" -ne 0 ]; then exit "$status"; fi
    i=$((i+1))
   done
  ' runtime-batch "$out/$role" "$cell/stdout" "$cell/stderr" "$cell/child-statuses" "$batches" > "$cell/batch.stdout" 2> "$cell/resources"
  finished=$("$clock" +%s%N)
  printf '%s\n' "$((finished-started))" > "$cell/wall-ns"
  cmp "$out/expected" "$cell/stdout"
  [[ ! -s $cell/stderr && ! -s $cell/batch.stdout ]] || exit 1
  awk -v n="$batches" '$0!=0 {bad=1} END {if(NR!=n || bad)exit 1}' "$cell/child-statuses"
  awk -v sample="$sample" -v role="$role" -v batch="$batches" -v ns="$((finished-started))" '
   $2=="real" && $4=="user" && $6=="sys" {user=$3;sys=$5;found++}
   $2=="maximum" && $3=="resident" {rss=$1;found++}
   END {if(found!=2 || ns<=0 || rss<=0)exit 1;printf "syntax_tool\t%s\t%d\t%d\t0\t%.6f\t%.6f\t%.6f\t%d\n",role,sample,batch,ns/1000000000/batch,user/batch,sys/batch,rss}
  ' "$cell/resources" >> "$out/timings.tsv"
 done
 printf 'syntax_tool: rotating sample %s passed\n' "$sample"
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
printf 'Seven rotating samples of five whole-programme executions per role pass exact output, child status and closing identities. Timer/timeout batch footprint is distinct from later native-root observations.\n' > "$out/DONE"
