#!/usr/bin/env bash
set -euo pipefail
compiler=${1:?compiler required}
out=${2:?new output directory required}
shards=${3:-10}
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261019
probe=$base/llvm-memory-probe
[[ -f $base/llvm-ir-rewrite/seven-pairs/DONE && ! -e $out && -x $compiler ]]
[[ $shards =~ ^[1-9][0-9]?$ ]] && (( shards <= 16 ))
mkdir "$out"
compiler=$(CDPATH= cd -- "$(dirname "$compiler")" && pwd)/$(basename "$compiler")
out=$(CDPATH= cd -- "$out" && pwd)
cp "$compiler" "$out/builder"
compiler=$out/builder
shasum -a 256 "$compiler" "$0" "$probe/process-memory.awk" "$probe/observer-test.sh" > "$out/tools.sha256"
for name in opt llc clang++ llvm-mc llvm-ar ld64.lld llvm-strip llvm-nm llvm-extract; do
	tool=$(sh "$root/scripts/llvm-tool.sh" "$name")
	shasum -a 256 "$tool" >> "$out/tools.sha256"
	printf '%s\t%s\n' "$name" "$tool" >> "$out/tool-paths.tsv"
done
bash "$probe/observer-test.sh" "$out/observer-test" > "$out/observer-test.log" 2>&1
(cd "$root" && git ls-files -z --cached --others --exclude-standard -- mehc stdlib | xargs -0 shasum -a 256) > "$out/sources.sha256"
git -C "$root" rev-parse HEAD > "$out/revision"
uname -a > "$out/host"
sysctl -n machdep.cpu.brand_string hw.memsize hw.ncpu >> "$out/host"
ps -axo pid=,ppid=,rss=,comm= >/dev/null
date_bin=$(command -v gdate)
printf 'diagnostic full LLVM self-build, Darwin/arm64 host/target; generic CPU; balanced; full static; tracing; nominal observer interval0.05s plus overhead; shards%s explicitly selected; new configured dependency cache; installed artifacts follow ordinary selection; sum of process RSS can count shared pages more than once; sampled peaks are lower bounds; not a throughput run or heap measurement\n' "$shards" > "$out/policy"
printf 'elapsed_ns\tcompiler_rss\ttree_rss\topt_rss\tllc_sum_rss\tllc_max_rss\tllc_count\tother_child_rss\tchild_count\n' > "$out/rss.tsv"
printf 'unix_ns\tpid\tppid\trss_bytes\tcommand\n' > "$out/processes.tsv"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS
started_ns=$("$date_bin" +%s%N)
printf '%s\n' "$started_ns" > "$out/started-unix-ns"
MEH_BACKEND=llvm MEH_LLVM_SHARDS=$shards MEH_TRACE_PHASES=1 MEH_CACHE_DIR="$out/cache" \
	/usr/bin/time -l -o "$out/resources" /bin/sh -c 'printf "%s\n" "$$" > "$1"; shift; exec "$@"' \
	profile "$out/compiler.pid" "$compiler" build "$root/mehc" --stdlib "$root/stdlib" --runtime full \
	--static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/mehc" > "$out/build.stdout" 2> "$out/build.stderr" &
timer_pid=$!
# If observation fails, retain the failed run and reap its build before this
# driver exits, so a later serial measurement cannot overlap an orphaned job.
finish() {
	local run_rc=$?
	if [[ -n ${timer_pid:-} ]]; then wait "$timer_pid" || true; fi
	return "$run_rc"
}
trap finish EXIT
while kill -0 "$timer_pid" 2>/dev/null; do
	if [[ -s $out/compiler.pid ]]; then
		compiler_pid=$(cat "$out/compiler.pid")
		now_ns=$("$date_bin" +%s%N)
		memory=$(ps -axo pid=,ppid=,rss=,comm= | awk -v root="$compiler_pid" -v stamp="$now_ns" -v raw="$out/processes.tsv" -f "$probe/process-memory.awk")
		printf '%s\t%s\n' "$((now_ns - started_ns))" "$memory" >> "$out/rss.tsv"
	fi
	sleep 0.05
done
if ! wait "$timer_pid"; then tail -n 60 "$out/build.stderr" >&2; exit 1; fi
timer_pid=
awk -F '\t' 'NR==1 {header=$0} NR>1 && $3>peak {peak=$3; row=$0} END {if (peak<=0) exit 1; print header; print row}' "$out/rss.tsv" > "$out/tree-peak-components.tsv"
awk -f "$root/bench/selfhost/phase-summary.awk" "$out/build.stderr" > "$out/phases.txt"
"$out/mehc" check "$root/examples/basics/hello.meh" --stdlib "$root/stdlib" > "$out/output-check" 2>&1
(cd "$root" && shasum -a 256 -c "$out/sources.sha256") > "$out/source-check"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-check"
[[ $(git -C "$root" rev-parse HEAD) == "$(cat "$out/revision")" ]]
printf 'full LLVM build and output/source/tool checks passed; sampled RSS components recorded\n' > "$out/DONE"
