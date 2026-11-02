#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-frame-exits
out=$base/memory
observer=$out/tool/observe
cache=$base/compiler-pairs/cache
[[ -f $base/programmes/DONE && -f $base/programmes-baseline/DONE && -f $base/extra-checks/DONE && ! -e $cache ]] || exit 1
# Same bounded workload and warmed role caches as the completed build screen;
# earlier identical diagnostics needed far less than this 200 MB reserve.
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 200000000 < 3000000000 )) || exit 1
shasum -a 256 "$0" "$observer" "$out/tool/observe.c" "$out/tool/controls.rb" "$out/tool/process-memory.awk" "$out/tool/observer-test.sh" "$root/bench/selfhost/phase-summary.awk" /bin/ps "$base/compiler-pairs/builders/baseline" "$base/compiler-pairs/builders/candidate" > "$out/inputs.sha256"
(cd "$root"; git ls-files -z mehc stdlib scripts | xargs -0 shasum -a 256) > "$out/sources.sha256"
if [[ -f $out/tool/controls-v2/CONTROLS ]]; then
 # The initial attempt completed calibration and stopped on an incorrect
 # linker metadata pathname before any compiler run. Preserve those controls.
 shasum -a 256 -c "$out/tool/controls-v2/control-inputs.sha256" > "$out/resume-control-inputs"
 awk -v driver="$0" -v absolute="$base/memory.sh" '$2!=driver && $2!=absolute' "$out/setup-failed-inputs.sha256" > "$out/resume-tools.sha256"
 shasum -a 256 -c "$out/resume-tools.sha256" > "$out/resume-tools-check"
 cmp "$out/process-controls/expected" "$out/process-controls/actual" || exit 1
 cmp "$out/process-controls/zero" "$out/process-controls/missing" || exit 1
 [[ $(wc -l < "$out/process-controls/subtree") == 5 ]] || exit 1
else
 bash "$out/tool/observer-test.sh" "$out/process-controls" > "$out/process-controls.log" 2>&1
 ruby "$out/tool/controls.rb" > "$out/kernel-controls.log" 2>&1
fi

unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT CXX MEH_LLVM_PREFIX
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$cache TMPDIR=$base/compare-tmp
SELFHOST_SCRIPTS_DIR=$root/scripts
source "$root/scripts/selfhost-lib.sh"
clock=$(command -v gdate)
ar_tool=$(cat "$base/compiler-pairs/archive-tool")
shasum -a 256 "$ar_tool" "$clock" /usr/bin/time /usr/bin/size /usr/bin/codesign /opt/homebrew/opt/llvm/bin/llvm-mc /opt/homebrew/opt/llvm/bin/clang++ /opt/homebrew/opt/lld/bin/ld64.lld >> "$out/inputs.sha256"
for role in baseline candidate; do
 cell=$out/$role
 producer=$base/compiler-pairs/builders/$role
 mkdir "$cell"
 mv "$base/compiler-pairs/cache-$role" "$cache"
 job=
 trap 'status=$?; if [[ -n ${job:-} ]]; then wait "$job" || true; fi; if [[ -d $cache ]]; then mv "$cache" "$base/compiler-pairs/cache-$role"; fi; exit "$status"' EXIT
 bash "$root/scripts/runtime-object-hashes.sh" "$cache" "$ar_tool" "$cell/runtime-before"
 cmp "$base/compiler-pairs/cold-1-$role.runtime-sha256" "$cell/runtime-before.runtime-sha256" || exit 1
 printf 'unix_ns\tpid\tppid\trss_bytes\tcommand\n' > "$cell/processes.tsv"
 printf 'elapsed_ns\troot_rss_bytes\ttree_rss_bytes\topt_rss_bytes\tllc_sum_rss_bytes\tllc_max_rss_bytes\tllc_count\tother_rss_bytes\tchild_count\n' > "$cell/rss.tsv"
 started=$("$clock" +%s%N)
 MEH_TRACE_PHASES=1 /usr/bin/time -l -o "$cell/resources" "$observer" "$cell/kernel-peak.tsv" "$cell/kernel-rss.tsv" -- "$producer" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$cell/output" > "$cell/build.stdout" 2> "$cell/build.stderr" &
 job=$!
 while kill -0 "$job" 2>/dev/null; do
  snapshot=$(ps -axo pid=,ppid=,rss=,comm=)
  if [[ ! -s $cell/compiler.pid ]]; then
   pid=$(printf '%s\n' "$snapshot" | awk -v builder="$producer" '$4==builder {if(found++)exit 1;print $1}')
   [[ -z $pid ]] || printf '%s\n' "$pid" > "$cell/compiler.pid"
  fi
  if [[ -s $cell/compiler.pid ]]; then
   pid=$(cat "$cell/compiler.pid")
   now=$("$clock" +%s%N)
   row=$(printf '%s\n' "$snapshot" | awk -v root="$pid" -v stamp="$now" -v raw="$cell/processes.tsv" -f "$out/tool/process-memory.awk")
   printf '%s\t%s\n' "$((now-started))" "$row" >> "$cell/rss.tsv"
  fi
  sleep 0.05
 done
 if ! wait "$job"; then cat "$cell/build.stderr" >&2; exit 1; fi
 [[ $(selfhost_hash "$cell/output" "$cell") == $(cat "$base/compiler-pairs/golden.sha256") ]] || exit 1
 bash "$root/scripts/runtime-object-hashes.sh" "$cache" "$ar_tool" "$cell/runtime-after"
 cmp "$cell/runtime-before.runtime-sha256" "$cell/runtime-after.runtime-sha256" || exit 1
 awk -v format=numeric -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.tsv"
 awk -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.txt"
 /usr/bin/size -m "$producer" > "$cell/builder-sections.txt"
 /usr/bin/size -m "$cell/output" > "$cell/output-sections.txt"
 mv "$cache" "$base/compiler-pairs/cache-$role"
 trap - EXIT
 printf '%s: phase/kernel/tree diagnostic and output identity pass\n' "$role"
done
(cd "$root"; shasum -a 256 -c "$out/sources.sha256") > "$out/sources-after"
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
printf 'Separate warm-cache phase/kernel-root/process-tree diagnostics pass fresh observer controls, output identities and closing source/tool/producer guards. Not benchmark samples or heap/allocation accounting.\n' > "$out/DONE"
