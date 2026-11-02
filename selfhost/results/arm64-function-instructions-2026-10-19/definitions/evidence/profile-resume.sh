#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-function-instructions-v3-20261019
base=/tmp/meh-arm64-resume-20261019
work=$base/arm64-function-instructions-v3
built=$work/preparation
out=$work/profiles
observer=$base/llvm-memory-probe/process-memory.awk
[[ -f $work/MEASURED && -f $out/baseline/resources && -f $out/first-attempt-tool-check && ! -e $out/candidate && ! -f $out/DONE ]]
[[ $(wc -l < "$out/summary.tsv") -eq 1 ]]
cd "$root"
shasum -a 256 -c "$out/tools.sha256" > "$out/resume-original-tool-check"
shasum -a 256 -c "$built/main-after.sha256" > "$out/resume-main-before-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$out/resume-tree-before-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/main-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/tree-revision")" ]]
shasum -a 256 "$0" > "$out/resume-tools.sha256"
size_tool=$(sh "$root/scripts/llvm-tool.sh" llvm-size)
date_bin=$(command -v gdate)
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS
export SELFHOST_SCRIPTS_DIR=$root/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
printf 'Original baseline build succeeded; first driver stopped on absent counter line. Normal-return version control reports counters, but build CLI diagnosticExit invokes direct exit before generated telemetry shutdown. Keep original failed script/log and all raw records. Finalise baseline and run candidate only, retaining the SAME enabled MEH_MEMORY_STATS flag for matched instrumentation. Build-command allocation events remain unavailable; do not present missing reports as zero. Profiles remain ordered diagnostic observations, not throughput samples or heap bytes. No source/runtime change.\n' > "$out/resume-policy"
configuration=baseline
cell=$out/baseline
 awk -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.txt"
 awk -v format=numeric -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.tsv"
 printf 'unavailable: build handler diagnosticExit bypasses runtimeTelemetryShutdown; missing report is not zero events\n' > "$cell/counter-status.txt"
 "$cell/mehc" check "$root/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$cell/validation" 2>&1
 selfhost_hash "$cell/mehc" "$out" > "$cell/content.sha256"
 shasum -a 256 "$cell/mehc" > "$cell/raw.sha256"
 "$size_tool" -A "$cell/mehc" > "$cell/sections.txt"
 peaks=$(awk -F '\t' 'NR>1 {if($2>root)root=$2; if($3>tree)tree=$3; samples++} END {if(root<=0 || tree<root || samples<1)exit 1; printf "%.0f %.0f %d\n",root,tree,samples}' "$cell/rss.tsv")
 read -r compiler_peak tree_peak samples <<< "$peaks"
 sections=$(awk '$1 ~ /^__/ && $2 ~ /^[0-9]+$/ {sum+=$2} END {if(sum<=0)exit 1; printf "%.0f",sum}' "$cell/sections.txt")
 awk -v builder="$configuration" -v compiler="$compiler_peak" -v tree="$tree_peak" -v samples="$samples" -v bytes="$(stat -f %z "$cell/mehc")" -v sections="$sections" '
  $2=="real" {wall=$1; user=$3; system_s=$5; seen++}
  $2=="maximum" && $3=="resident" {rss=$1; seen++}
  END {if(seen!=2 || rss<=0)exit 1; printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n",builder,wall,user,system_s,rss,compiler,tree,samples,bytes,sections}
 ' "$cell/resources" >> "$out/summary.tsv"
 printf '%s profile passed\n' "$configuration"
timer_pid=
finish() {
 local result=$?
 if [[ -n ${timer_pid:-} ]]; then wait "$timer_pid" || true; fi
 return "$result"
}
trap finish EXIT
for configuration in candidate; do
 cell=$out/$configuration
 mkdir "$cell"
 [[ ! -e $out/cache ]]
 printf 'elapsed_ns\tcompiler_rss_bytes\ttree_rss_bytes\topt_rss_bytes\tllc_sum_rss_bytes\tllc_max_rss_bytes\tllc_count\tother_child_rss_bytes\tchild_count\n' > "$cell/rss.tsv"
 printf 'unix_ns\tpid\tppid\trss_bytes\tcommand\n' > "$cell/processes.tsv"
 started_ns=$("$date_bin" +%s%N)
 printf '%s\n' "$started_ns" > "$cell/started-unix-ns"
 MEH_BACKEND= MEH_ARM64_PIPELINE=neon MEH_TRACE_PHASES=1 MEH_MEMORY_STATS=1 MEH_CACHE_DIR="$out/cache" \
  /usr/bin/time -l -o "$cell/resources" /bin/sh -c 'printf "%s\n" "$$" > "$1"; shift; exec "$@"' \
  profile "$cell/compiler.pid" "$out/builders/$configuration" build "$root/mehc" --stdlib "$root/stdlib" \
  --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/mehc" > "$cell/build.stdout" 2> "$cell/build.stderr" &
 timer_pid=$!
 while kill -0 "$timer_pid" 2>/dev/null; do
  if [[ -s $cell/compiler.pid ]]; then
   compiler_pid=$(cat "$cell/compiler.pid")
   now_ns=$("$date_bin" +%s%N)
   memory=$(ps -axo pid=,ppid=,rss=,comm= | awk -v root="$compiler_pid" -v stamp="$now_ns" -v raw="$cell/processes.tsv" -f "$observer")
   printf '%s\t%s\n' "$((now_ns - started_ns))" "$memory" >> "$cell/rss.tsv"
  fi
  sleep 0.05
 done
 if wait "$timer_pid"; then timer_pid=; else result=$?; tail -n 60 "$cell/build.stderr" >&2; exit "$result"; fi
 cp "$out/mehc" "$cell/mehc"
 mv "$out/cache" "$cell/cache"
 awk -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.txt"
 awk -v format=numeric -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.tsv"
 printf 'unavailable: build handler diagnosticExit bypasses runtimeTelemetryShutdown; missing report is not zero events\n' > "$cell/counter-status.txt"
 "$cell/mehc" check "$root/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$cell/validation" 2>&1
 selfhost_hash "$cell/mehc" "$out" > "$cell/content.sha256"
 shasum -a 256 "$cell/mehc" > "$cell/raw.sha256"
 "$size_tool" -A "$cell/mehc" > "$cell/sections.txt"
 peaks=$(awk -F '\t' 'NR>1 {if($2>root)root=$2; if($3>tree)tree=$3; samples++} END {if(root<=0 || tree<root || samples<1)exit 1; printf "%.0f %.0f %d\n",root,tree,samples}' "$cell/rss.tsv")
 read -r compiler_peak tree_peak samples <<< "$peaks"
 sections=$(awk '$1 ~ /^__/ && $2 ~ /^[0-9]+$/ {sum+=$2} END {if(sum<=0)exit 1; printf "%.0f",sum}' "$cell/sections.txt")
 awk -v builder="$configuration" -v compiler="$compiler_peak" -v tree="$tree_peak" -v samples="$samples" -v bytes="$(stat -f %z "$cell/mehc")" -v sections="$sections" '
  $2=="real" {wall=$1; user=$3; system_s=$5; seen++}
  $2=="maximum" && $3=="resident" {rss=$1; seen++}
  END {if(seen!=2 || rss<=0)exit 1; printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n",builder,wall,user,system_s,rss,compiler,tree,samples,bytes,sections}
 ' "$cell/resources" >> "$out/summary.tsv"
 printf '%s profile passed\n' "$configuration"
done
cmp "$out/baseline/content.sha256" "$out/candidate/content.sha256"
shasum -a 256 -c "$built/main-after.sha256" > "$out/main-after-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$out/tree-after-check"
shasum -a 256 -c "$built/builders.sha256" > "$out/builders-after-check"
shasum -a 256 -c "$work/actual-tools.sha256" > "$out/actual-tools-after-check"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/main-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/tree-revision")" ]]
printf 'two diagnostic builds, output identity, build-command allocator reports unavailable, observer controls and source/producer/tool/HEAD checks passed; not a throughput cohort or heap-byte measurement\n' > "$out/DONE"
shasum -a 256 -c "$out/resume-tools.sha256" > "$out/resume-tool-check"
cat "$out/summary.tsv"
