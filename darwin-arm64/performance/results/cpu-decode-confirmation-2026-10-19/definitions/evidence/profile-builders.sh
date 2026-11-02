#!/usr/bin/env bash
# Diagnostic runs only: phase tracing and process-table sampling add overhead.
set -euo pipefail
root=/Users/orb/src/meh
if [[ $# != 3 ]]; then echo 'usage: profile-builders.sh BASELINE CANDIDATE NEW_OUTPUT' >&2; exit 2; fi
baseline=$1; candidate=$2; out=$3
[[ -x $baseline && -x $candidate && ! -e $out ]]
mkdir "$out"
out=$(CDPATH= cd -- "$out" && pwd)
mkdir "$out/builders"
cp "$baseline" "$out/builders/baseline"
cp "$candidate" "$out/builders/candidate"
shasum -a 256 "$out/builders/"* > "$out/builders.sha256"
git -C "$root" rev-parse HEAD > "$out/revision"
git -C "$root" status --short > "$out/worktree-status"
snapshot() {
 (cd "$root"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort |
  while IFS= read -r file; do shasum -a 256 "$file"; done)
}
snapshot > "$out/sources.sha256"
uname -a > "$out/host"
sysctl -n machdep.cpu.brand_string hw.memsize hw.ncpu >> "$out/host"
size_tool=$(sh "$root/scripts/llvm-tool.sh" llvm-size)
date_bin=$(command -v gdate)
timeout_bin=$(command -v gtimeout || command -v timeout)
printf 'profiling only; fresh dependency cache per configuration; generic CPU default; balanced; full static runtime/stdlib; force; nominal RSS sample sleep 0.05 seconds plus observer overhead\n' > "$out/policy"
printf 'configuration\twall_s\tuser_s\tsystem_s\tbsd_peak_rss_bytes\tsampled_compiler_peak_rss_bytes\tsampled_tree_peak_rss_bytes\tsamples\texecutable_bytes\tloaded_section_bytes\n' > "$out/summary.tsv"
ps -axo pid=,ppid=,rss= >/dev/null
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS
for configuration in baseline candidate llvm; do
 cell="$out/$configuration"; mkdir "$cell"
 builder="$out/builders/$configuration"; backend=; pipeline=neon
 if [[ $configuration == llvm ]]; then builder="$out/builders/candidate"; backend=llvm; pipeline=; fi
 printf 'elapsed_ns\tcompiler_rss_bytes\ttree_rss_bytes\n' > "$cell/rss.tsv"
 started_ns=$("$date_bin" +%s%N)
 MEH_BACKEND=$backend MEH_ARM64_PIPELINE=$pipeline MEH_TRACE_PHASES=1 MEH_CACHE_DIR="$cell/cache" \
  /usr/bin/time -l -o "$cell/resources" /bin/sh -c 'printf "%s\n" "$$" > "$1"; shift; exec "$@"' \
  profile "$cell/compiler.pid" "$builder" build "$root/mehc" --stdlib "$root/stdlib" --runtime full \
  --static-runtime --static-stdlib -Obalanced --force -o "$cell/mehc" > "$cell/build.stdout" 2> "$cell/build.stderr" & timer_pid=$!
 compiler_peak=0; tree_peak=0; samples=0
 while kill -0 "$timer_pid" 2>/dev/null; do
  if [[ -s $cell/compiler.pid ]]; then
   compiler_pid=$(cat "$cell/compiler.pid")
   memory=$(ps -axo pid=,ppid=,rss= | awk -v root="$compiler_pid" '
    { parent[$1]=$2; rss[$1]=$3*1024 }
    function total(pid, sum, child) {
     sum=rss[pid]; for (child in parent) if (parent[child] == pid) sum+=total(child)
     return sum
    }
    END { printf "%.0f %.0f\n", rss[root]+0,total(root)+0 }')
   read -r compiler_rss tree_rss <<< "$memory"
   if (( compiler_rss > compiler_peak )); then compiler_peak=$compiler_rss; fi
   if (( tree_rss > tree_peak )); then tree_peak=$tree_rss; fi
   samples=$((samples + 1))
   now_ns=$("$date_bin" +%s%N)
   printf '%s\t%s\t%s\n' "$((now_ns - started_ns))" "$compiler_rss" "$tree_rss" >> "$cell/rss.tsv"
  fi
  sleep 0.05
 done
 if ! wait "$timer_pid"; then cat "$cell/build.stderr" >&2; exit 1; fi
 (( compiler_peak > 0 && tree_peak >= compiler_peak && samples > 0 ))
 awk -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.txt"
 awk -v format=numeric -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.tsv"
 "$cell/mehc" check "$root/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$cell/validation" 2>&1
 "$size_tool" -A "$cell/mehc" > "$cell/sections.txt"
 sections=$(awk '$1 ~ /^__/ && $2 ~ /^[0-9]+$/ { total+=$2 } END { printf "%.0f", total }' "$cell/sections.txt")
 awk -v config="$configuration" -v compiler="$compiler_peak" -v tree="$tree_peak" -v samples="$samples" \
  -v size="$(stat -f %z "$cell/mehc")" -v sections="$sections" '
  $2 == "real" { wall=$1; user=$3; system_s=$5; seen++ }
  $2 == "maximum" && $3 == "resident" { rss=$1; seen++ }
  END { if (seen != 2 || rss <= 0 || sections <= 0) exit 2;
   printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n",config,wall,user,system_s,rss,compiler,tree,samples,size,sections }
 ' "$cell/resources" >> "$out/summary.tsv"
 echo "profile $configuration complete"
done
snapshot > "$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
shasum -a 256 -c "$out/builders.sha256" > "$out/builder-validation"
printf 'all three diagnostic configurations and output checks passed; sampled RSS is a lower bound, and timings include profiling overhead\n' > "$out/DONE"
cat "$out/summary.tsv"
