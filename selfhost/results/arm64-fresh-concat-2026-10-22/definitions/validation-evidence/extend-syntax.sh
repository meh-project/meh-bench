#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-fresh-concat
out=$base/syntax-runtime
[[ -f $out/DONE && ! -e $out/first-seven ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 50000000 < 3000000000 )) || exit 1
export MEHPROCS=1 MEH_LLVM_SHARDS=1
unset MEH_LEAK MEH_MEMORY_STATS MEH_PROFILE MEH_TRACE_PHASES MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT
clock=$(command -v gdate)
timeout_bin=$(command -v gtimeout)
batches=5
shasum -a 256 -c "$out/inputs.sha256" > "$out/extension-original-inputs-before"
shasum -a 256 "$base/extend-syntax.sh" "$out/timings.tsv" "$out/expected" > "$out/extension-inputs.sha256"
mkdir "$out/first-seven"
cp "$out/timings.tsv" "$out/first-seven/timings.tsv"
cp "$out/DONE" "$out/first-seven/DONE"
ruby - "$out" <<'CHECK'
require 'csv'
o=ARGV[0]; rows=CSV.read(o+'/timings.tsv',headers:true,col_sep:"\t")
roles=%w[baseline candidate llvm]
expected=(1..7).flat_map { |n| roles.rotate((n-1)%3).map { |r| [n.to_s,r] } }
raise 'first seven order/status/batch' unless rows.map { |r| [r['sample'],r['backend']] }==expected && rows.all? { |r| r['status']=='0' && r['batch_count']=='5' }
CHECK
# Pin the immutable copied prefix, not the table being deliberately appended.
shasum -a 256 "$base/extend-syntax.sh" "$out/first-seven/timings.tsv" "$out/expected" > "$out/extension-fixed-inputs.sha256"
roles=(baseline candidate llvm)
for ((sample=8;sample<=15;sample++)); do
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
ruby - "$out" <<'CHECK'
require 'csv'
o=ARGV[0]
raise 'changed first seven' unless File.binread(o+'/timings.tsv').start_with?(File.binread(o+'/first-seven/timings.tsv'))
rows=CSV.read(o+'/timings.tsv',headers:true,col_sep:"\t"); roles=%w[baseline candidate llvm]
expected=(1..15).flat_map { |n| roles.rotate((n-1)%3).map { |r| [n.to_s,r] } }
raise 'fifteen order/status/batch' unless rows.map { |r| [r['sample'],r['backend']] }==expected && rows.all? { |r| r['status']=='0' && r['batch_count']=='5' }
CHECK
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
shasum -a 256 -c "$out/extension-fixed-inputs.sha256" > "$out/extension-inputs-after"
printf 'Fifteen rotating samples of five whole-programme executions per role pass exact output, status and closing identities; original seven rows unchanged. Timeout/batch peak RSS remains distinct from native-root observations.\n' > "$out/DONE"
touch "$out/EXTENDED"
