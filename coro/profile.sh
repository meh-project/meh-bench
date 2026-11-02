#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

# Keep pass diagnostics visible even when a pass's stderr is retained as an
# artefact below.
exec 3>&2

DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -z "${MEHC:-}" ]; then
	MEHC="mehc"
fi
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
if [ -z "${MEH_RUNTIME:-}" ] && [ -f "$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp" ]; then
	export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"
fi
PROCS="${PROCS:-1}"
meh_build_args=()
if [ "${FIXED_WORKERS:-0}" = 1 ]; then
	meh_build_args=(--workers "$PROCS")
fi
INTERVAL="${PROFILE_INTERVAL_US:-250}"
PROFILE_MAX="${PROFILE_MAX_SAMPLES:-1000000}"
PROFILE_TIMEOUT_S="${PROFILE_TIMEOUT_S:-30}"
TIMING_RATE="${TIMING_RATE:-1024}"
TRACE_SAMPLE_RATE="${TRACE_SAMPLE_RATE:-1000}"
PROFILE_DIR="${PROFILE_DIR:-${TMPDIR:-/tmp}/meh-coro-profile-$$}"
mkdir -p "$PROFILE_DIR"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/meh-coro-build.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
if [ -z "${MEH_CACHE_DIR:-}" ]; then
	export MEH_CACHE_DIR="$TMP/cache"
fi

run_timed() {
	local pass=$1
	shift
	local status
	if perl -e 'alarm shift; exec @ARGV' "$PROFILE_TIMEOUT_S" "$@"; then
		return 0
	else
		status=$?
	fi
	if ((status == 142)); then
		echo "profile pass '$pass' timed out after ${PROFILE_TIMEOUT_S}s" >&3
	else
		echo "profile pass '$pass' failed (status $status)" >&3
	fi
	echo "profile artefacts retained in $PROFILE_DIR" >&3
	return "$status"
}

if (($# > 0)); then
	workloads=("$@")
elif [[ -n "${WORKLOADS:-}" ]]; then
	read -r -a workloads <<<"$WORKLOADS"
else
	workloads=(spawnwarm fanout spawnburst pingpong mass depth select)
fi
for name in "${workloads[@]}"; do
	[[ -f "$DIR/meh/$name.meh" ]] || { echo "unknown coroutine workload: $name" >&2; exit 2; }
	bin="$TMP/${name}_meh"
	profile="$PROFILE_DIR/$name.profile"
	trace="$PROFILE_DIR/$name.trace"
	"$MEHC" build "$DIR/meh/$name.meh" -o "$bin" --runtime full --profile-symbols --force \
		${meh_build_args[@]+"${meh_build_args[@]}"}
	run_timed cpu env MEHPROCS="$PROCS" MEH_PROFILE_INTERVAL_US="$INTERVAL" \
		MEH_PROFILE_MAX_SAMPLES="$PROFILE_MAX" MEH_PROFILE_OUTPUT="$profile" \
		"$bin" >"$PROFILE_DIR/$name.out" 2>"$PROFILE_DIR/$name.profile.err"
	run_timed stats env MEHPROCS="$PROCS" MEH_CORO_STATS=1 "$bin" \
		>"$PROFILE_DIR/$name.stats.out" 2>"$PROFILE_DIR/$name.stats"
	run_timed timing env MEHPROCS="$PROCS" MEH_CORO_STATS=1 \
		MEH_CORO_TIMING_RATE="$TIMING_RATE" "$bin" \
		>"$PROFILE_DIR/$name.timing.out" 2>"$PROFILE_DIR/$name.timing"
	run_timed trace env MEHPROCS="$PROCS" MEH_CORO_TRACE_OUTPUT="$trace" \
		MEH_CORO_TRACE_MAX_EVENTS="${TRACE_SAMPLE_CAPACITY:-100000}" \
		MEH_CORO_TRACE_SAMPLE_RATE="$TRACE_SAMPLE_RATE" \
		"$bin" >"$PROFILE_DIR/$name.trace.out" 2>"$PROFILE_DIR/$name.trace.err"
	if ! awk 'NR == 1 && $0 == "MEHPROFILE 3" { header=1 }
		$1 == "samples" && $2 > 0 { samples=1 }
		$1 == "sample" && NF > 1 { record=1 }
		END { exit !(header && samples && record) }' "$profile"; then
		echo "missing or empty sampler output: $profile" >&3
		exit 1
	fi
	if ! awk 'NR == 1 && $0 == "MEHCOROTRACE 3" { header=1 }
		$1 == "event" && NF >= 6 { record=1 }
		END { exit !(header && record) }' "$trace"; then
		echo "missing or empty trace output: $trace" >&3
		exit 1
	fi
	echo "== $name (PROCS=$PROCS, cpu_interval=${INTERVAL}us, cpu_capacity=${PROFILE_MAX}, timing_rate=1/$TIMING_RATE, trace_capacity=${TRACE_SAMPLE_CAPACITY:-100000}, trace_rate=1/$TRACE_SAMPLE_RATE) =="
	sed -n '1,3p' "$PROFILE_DIR/$name.out"
	"$ROOT/scripts/profile-report.sh" "$profile" "$bin" | tee "$PROFILE_DIR/$name.report" | sed -n '1,20p'
	"$DIR/trace-report.sh" "$trace"
	sed -n '1,2p' "$PROFILE_DIR/$name.stats"
	sed -n '1,2p' "$PROFILE_DIR/$name.timing"
	dropped="$(awk '/^dropped / {print $2; exit}' "$profile" 2>/dev/null || true)"
	[ -n "$dropped" ] && echo "dropped samples: $dropped"
done

echo "profile reports: $PROFILE_DIR"
