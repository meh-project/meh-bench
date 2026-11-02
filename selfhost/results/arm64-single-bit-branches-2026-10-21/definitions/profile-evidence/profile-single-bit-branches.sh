#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261019
work=/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches
tree=/tmp/meh-arm64-single-bit-branches-20261021
out=$work/profiles
observer=$base/llvm-memory-probe/process-memory.awk
[[ -f $work/MEASURED && -f $work/PROGRAMMES_MEASURED && -f $work/CONFIRMED && -f $work/RUNTIME_CONFIRMED && ! -e $out ]] || { printf "missing completed ordinary measurements or output already exists\n" >&2; exit 1; }
mkdir -p "$out/builders"
cd "$root"
shasum -a 256 -c "$work/measurement-root-inputs-after.sha256" > "$out/main-before-check"
shasum -a 256 -c "$work/seven-pairs/builders.sha256" > "$out/builders-before-check"
shasum -a 256 -c "$work/wider/tools.sha256" > "$out/actual-tools-before-check"
snapshot() {
 rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
}
snapshot > "$out/inventory-before.sha256"
git rev-parse HEAD > "$out/main-revision"
git status --short > "$out/status-before"
git -C "$tree" rev-parse HEAD > "$out/candidate-revision"
git -C "$tree" status --short > "$out/candidate-status-before"
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$out/candidate-source-before-check"
awk '$2 !~ /^bench\//' "${work%/*}/zero-branches/selfhost/sources.sha256" > "$out/predecessor-baseline-compiler-inputs.sha256"
(cd /tmp/meh-arm64-zero-branches-20261020; shasum -a 256 -c "$out/predecessor-baseline-compiler-inputs.sha256") > "$out/predecessor-baseline-source-before-check"
shasum -a 256 -c "${work%/*}/zero-branches/selfhost/stages.sha256" > "$out/predecessor-baseline-producer-before-check"
git -C /tmp/meh-arm64-zero-branches-20261020 rev-parse HEAD > "$out/predecessor-baseline-revision"
git -C /tmp/meh-arm64-zero-branches-20261020 status --short > "$out/predecessor-baseline-status-before"
cp "$work/seven-pairs/builders/baseline" "$out/builders/baseline"
cp "$work/seven-pairs/builders/candidate" "$out/builders/candidate"
size_tool=$(sh "$root/scripts/llvm-tool.sh" llvm-size)
date_bin=$(command -v gdate)
shasum -a 256 "$0" "$observer" "$base/llvm-memory-probe/observer-test.sh" "$root/bench/selfhost/phase-summary.awk" "$root/scripts/selfhost-lib.sh" "$root/scripts/normalise-macho.pl" "$size_tool" "$date_bin" /bin/ps "$out/builders/"* > "$out/tools.sha256"
bash "$base/llvm-memory-probe/observer-test.sh" "$out/observer-controls" > "$out/observer-controls.log" 2>&1
uname -a > "$out/host"
sysctl -n machdep.cpu.brand_string hw.memsize hw.ncpu >> "$out/host"
pmset -g batt > "$out/power-before.txt"
ps -axo pid=,ppid=,rss=,comm= >/dev/null
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS
export SELFHOST_SCRIPTS_DIR=$root/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
printf 'Separate diagnostic pair, not throughput samples. Frozen current main input; generic CPU, balanced, neon, full static runtime/stdlib; phase tracing enabled, allocator-event counters disabled. Fresh cache contents per builder at the same active cache/output pathname; filesystem caches retained, no affinity. Nominal 50ms RSS observer sleep plus overhead; raw owned-process subtree samples retained. Reported time-l RSS may belong to a descendant; sampled root/tree distinct, shared pages can be counted repeatedly, snapshots miss spikes. Heap bytes, allocation volume and total reference-count events remain unavailable; do not infer them from RSS. Programme output compiles the frozen current main input.\n' > "$out/policy"
printf 'builder\twall_s\tuser_s\tsystem_s\treported_maxrss_bytes\tsampled_compiler_peak_rss_bytes\tsampled_tree_peak_rss_bytes\tsamples\texecutable_bytes\tallocated_section_bytes\n' > "$out/summary.tsv"
timer_pid=
finish() {
 local result=$?
 if [[ -n ${timer_pid:-} ]]; then wait "$timer_pid" || true; fi
 return "$result"
}
trap finish EXIT
for configuration in baseline candidate; do
 cell=$out/$configuration
 mkdir "$cell"
 [[ ! -e $out/cache ]] || { printf "active profile cache already exists\n" >&2; exit 1; }
 printf 'elapsed_ns\tcompiler_rss_bytes\ttree_rss_bytes\topt_rss_bytes\tllc_sum_rss_bytes\tllc_max_rss_bytes\tllc_count\tother_child_rss_bytes\tchild_count\n' > "$cell/rss.tsv"
 printf 'unix_ns\tpid\tppid\trss_bytes\tcommand\n' > "$cell/processes.tsv"
 started_ns=$("$date_bin" +%s%N)
 printf '%s\n' "$started_ns" > "$cell/started-unix-ns"
 MEH_BACKEND= MEH_ARM64_PIPELINE=neon MEH_TRACE_PHASES=1 MEH_CACHE_DIR="$out/cache" \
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
 printf 'Heap byte measurements unavailable. Allocator event reporting is disabled: build exits before telemetry shutdown; its partial event counters would not measure live heap or byte volume.\n' > "$cell/heap-status.txt"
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
printf 'Literal single-bit branch selection on compact layouts: preserve each content identity separately. Distinct output pathname from timed cohort means no cross-cohort content equality assertion; generated compilers each pass semantic check.\n' > "$out/output-policy"
shasum -a 256 -c "$work/measurement-root-inputs-after.sha256" > "$out/main-after-check"
shasum -a 256 -c "$work/seven-pairs/builders.sha256" > "$out/builders-after-check"
shasum -a 256 -c "$work/wider/tools.sha256" > "$out/actual-tools-after-check"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-check"
snapshot > "$out/inventory-after.sha256"
cmp "$out/inventory-before.sha256" "$out/inventory-after.sha256"
[[ $(git rev-parse HEAD) == "$(cat "$out/main-revision")" ]] || { printf "profile revision changed\n" >&2; exit 1; }
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$out/candidate-source-after-check"
git -C "$tree" status --short > "$out/candidate-status-after"
cmp "$out/candidate-status-before" "$out/candidate-status-after"
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/candidate-revision")" ]] || { printf 'candidate revision changed during diagnostic capture\n' >&2; exit 1; }
(cd /tmp/meh-arm64-zero-branches-20261020; shasum -a 256 -c "$out/predecessor-baseline-compiler-inputs.sha256") > "$out/predecessor-baseline-source-after-check"
shasum -a 256 -c "${work%/*}/zero-branches/selfhost/stages.sha256" > "$out/predecessor-baseline-producer-after-check"
git -C /tmp/meh-arm64-zero-branches-20261020 status --short > "$out/predecessor-baseline-status-after"
cmp "$out/predecessor-baseline-status-before" "$out/predecessor-baseline-status-after"
[[ $(git -C /tmp/meh-arm64-zero-branches-20261020 rev-parse HEAD) == "$(cat "$out/predecessor-baseline-revision")" ]] || { printf 'baseline source revision changed during timing\n' >&2; exit 1; }
printf 'two diagnostic builds, separately preserved output identities and semantic checks, observer controls and source/producer/tool/HEAD checks passed; not a throughput cohort or heap-byte measurement\n' > "$out/DONE"
cat "$out/summary.tsv"
