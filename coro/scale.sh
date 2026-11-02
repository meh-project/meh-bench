#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Measures coroutine scaling over task counts large enough to expose scheduler
# and stack-allocation non-linearity. The normal run.sh remains the latency
# shootout; this script reports per-task throughput and RSS growth.
#
# Usage:
#   ./scale.sh                  # 10K through 2M tasks, three paired samples
#   REPEATS=1 ./scale.sh        # quick full-range survey
#   PROCS=10 ./scale.sh         # scheduler scaling survey
#   TASKS='10000 50000' ./scale.sh
#   ./scale.sh --smoke          # two small sizes, one sample
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-mehc}"
GO_BIN="${GO_BIN:-go}"
REPEATS="${REPEATS:-3}"
TIMEOUT_S="${TIMEOUT_S:-120}"
TASKS="${TASKS:-10000 50000 100000 250000 500000 1000000 2000000}"

. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
command -v "$GO_BIN" >/dev/null 2>&1 || { echo "error: go not found (set GO_BIN)" >&2; exit 1; }

if [ -z "${MEH_RUNTIME:-}" ] && [ -f "$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp" ]; then
	export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"
fi
if command -v nproc >/dev/null 2>&1; then
	PROCS="${PROCS:-$(nproc)}"
else
	PROCS="${PROCS:-$(sysctl -n hw.ncpu 2>/dev/null || true)}"
	[ -n "$PROCS" ] || PROCS=1
fi
export GOMAXPROCS="$PROCS"
export MEHPROCS="$PROCS"

if [ "${1:-}" = "--smoke" ]; then
	TASKS="10000 50000"
	REPEATS=1
elif [ -n "${1:-}" ]; then
	echo "usage: $0 [--smoke]" >&2
	exit 2
fi

if ! [[ "$REPEATS" =~ ^[1-9][0-9]*$ ]]; then
	echo "error: REPEATS must be a positive integer" >&2
	exit 2
fi
previous_task=0
task_count=0
for task in $TASKS; do
	if ! [[ "$task" =~ ^[1-9][0-9]*$ ]] || [ "$task" -le "$previous_task" ]; then
		echo "error: TASKS must be strictly increasing positive integers" >&2
		exit 2
	fi
	previous_task="$task"
	task_count=$((task_count + 1))
done
if [ "$task_count" -eq 0 ]; then
	echo "error: TASKS must contain at least one task count" >&2
	exit 2
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export GOCACHE="$TMP/go-cache"
export GOPATH="$TMP/go-path"
if [ -z "${MEH_CACHE_DIR:-}" ]; then
	export MEH_CACHE_DIR="$TMP/cache"
fi

meh_build_args=()
if [ "${FIXED_WORKERS:-0}" = 1 ]; then
	meh_build_args=(--workers "$PROCS")
fi
workloads=(spawnlocal spawnwarm mass fanout)
labels=("local-spawn" "published-spawn" mass fanout)

build_meh() {
	local name="$1" output="$TMP/build-$1-meh.out"
	if "$MEHC" build "$DIR/meh/$name.meh" -o "$TMP/${name}_meh" --force \
		${meh_build_args[@]+"${meh_build_args[@]}"} >"$output" 2>&1; then
		return 0
	fi
	echo "build failed: meh/$name.meh" >&2
	sed -n '1,160p' "$output" >&2
	return 1
}

build_go() {
	local name="$1" output="$TMP/build-$1-go.out"
	if (cd "$DIR/go" && "$GO_BIN" build -o "$TMP/${name}_go" "./$name") >"$output" 2>&1; then
		return 0
	fi
	echo "build failed: go/$name" >&2
	sed -n '1,160p' "$output" >&2
	return 1
}

measure() {
	local name="$1" task="$2" bin="$3" output elapsed rss rc
	output="$(mktemp "$TMP/output.XXXXXX")" || return 1
	BENCH_TASKS="$task" perl -e 'alarm shift; exec @ARGV' "$TIMEOUT_S" "$bin" >"$output" 2>&1
	rc=$?
	if [ "$rc" -ne 0 ]; then
		echo "benchmark: $bin (tasks=$task) exited with status $rc" >&2
		sed -n '1,24p' "$output" >&2
		rm -f "$output"
		return "$rc"
	fi
	if ! awk -v name="$name" -v task="$task" '$1 == name && $2 == task && $3 == "->" && $4 == task { found=1 } END { exit !found }' "$output"; then
		echo "benchmark: $bin did not confirm $task completed tasks" >&2
		sed -n '1,12p' "$output" >&2
		rm -f "$output"
		return 1
	fi
	elapsed="$(awk '$1 == "bench_time_ns" { print $2; exit }' "$output")"
	rss="$(awk '$1 == "bench_peak_rss_bytes" { print $2; exit }' "$output")"
	rm -f "$output"
	if ! [[ "$elapsed" =~ ^[0-9]+$ ]] || ! [[ "$rss" =~ ^[0-9]+$ ]]; then
		echo "benchmark: $bin did not report integer timing and peak RSS" >&2
		return 1
	fi
	printf '%s %s\n' "$elapsed" "$rss"
}

median() {
	printf '%s\n' "$@" | sort -n | awk '
		{ value[NR]=$1 }
		END {
			if (NR % 2) printf "%.0f\n", value[(NR + 1) / 2]
			else printf "%.0f\n", (value[NR / 2] + value[NR / 2 + 1]) / 2
		}'
}

ns_per_task() { awk -v ns="$1" -v task="$2" 'BEGIN { printf "%.1f", ns / task }'; }
tasks_per_second() { awk -v ns="$1" -v task="$2" 'BEGIN { printf "%.0f", task * 1000000000 / ns }'; }
megabytes() { awk -v bytes="$1" 'BEGIN { printf "%.1f", bytes / 1048576 }'; }
incremental_bytes_per_task() {
	if [ "$1" -eq 0 ]; then printf '%s' '-'; return; fi
	awk -v beforeTask="$1" -v beforeRss="$2" -v task="$3" -v rss="$4" \
		'BEGIN { printf "%.1f", (rss - beforeRss) / (task - beforeTask) }'
}

echo "== building coroutine scalability workloads =="
for workload in "${workloads[@]}"; do
	build_meh "$workload" || exit 1
	build_go "$workload" || exit 1
done

echo "== coroutine scalability (median of $REPEATS paired samples; $PROCS procs) =="
echo "First growth value is unavailable because it has no prior task-count baseline."
printf '%-17s %9s %12s %12s %10s %12s %12s %12s %10s %12s\n' \
	"workload" "tasks" "meh ns/task" "meh task/s" "meh MB" "meh ΔB/task" \
	"go ns/task" "go task/s" "go MB" "go ΔB/task"
printf '%0.s-' {1..132}; printf '\n'

for index in "${!workloads[@]}"; do
	workload="${workloads[$index]}"
	label="${labels[$index]}"
	previous_task=0
	previous_meh_rss=0
	previous_go_rss=0
	for task in $TASKS; do
		meh_times=()
		meh_rss=()
		go_times=()
		go_rss=()
		for repeat in $(seq 1 "$REPEATS"); do
			if ((repeat % 2)); then order="meh go"; else order="go meh"; fi
			for language in $order; do
				if [ "$language" = meh ]; then
					result="$(measure "$workload" "$task" "$TMP/${workload}_meh")" || exit 1
					meh_times+=("${result% *}")
					meh_rss+=("${result##* }")
				else
					result="$(measure "$workload" "$task" "$TMP/${workload}_go")" || exit 1
					go_times+=("${result% *}")
					go_rss+=("${result##* }")
				fi
			done
		done
		meh_time="$(median "${meh_times[@]}")"
		meh_peak="$(median "${meh_rss[@]}")"
		go_time="$(median "${go_times[@]}")"
		go_peak="$(median "${go_rss[@]}")"
		printf '%-17s %9s %12s %12s %10s %12s %12s %12s %10s %12s\n' \
			"$label" "$task" "$(ns_per_task "$meh_time" "$task")" \
			"$(tasks_per_second "$meh_time" "$task")" "$(megabytes "$meh_peak")" \
			"$(incremental_bytes_per_task "$previous_task" "$previous_meh_rss" "$task" "$meh_peak")" \
			"$(ns_per_task "$go_time" "$task")" "$(tasks_per_second "$go_time" "$task")" \
			"$(megabytes "$go_peak")" \
			"$(incremental_bytes_per_task "$previous_task" "$previous_go_rss" "$task" "$go_peak")"
		previous_task="$task"
		previous_meh_rss="$meh_peak"
		previous_go_rss="$go_peak"
	done
done

echo
bench_report_compiler "meh" "$MEHC"
echo "go:   $($GO_BIN version)"
echo "host: $(uname -srm) ($PROCS procs)"
