#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Builds and runs the Meh vs Go coroutine shootout workloads. Each workload
# reports its own monotonic elapsed time; no shell timing command is involved.
#
# The Meh workloads are built with the self-hosted mehc compiler — the only
# compiler that is archived and distributed — so these numbers are the final
# compiler's performance. Set MEHC to another binary to compare.
#
# Usage:
#   ./run.sh                 # defaults: 5 repeats, one worker per CPU core
#   REPEATS=5 ./run.sh       # more repeats for stable timing
#   PROCS=2 ./run.sh         # pin both runtimes to 2 worker threads
#   MEHC=/path/to/mehc ./run.sh
#   FIXED_WORKERS=1 PROCS=2 ./run.sh # specialise Meh builds to two workers
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -z "${MEHC:-}" ]; then
	MEHC="mehc"
fi
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
GO_BIN="${GO_BIN:-go}"
command -v "$GO_BIN" >/dev/null 2>&1 || { echo "error: go not found on PATH (set GO_BIN to an executable)" >&2; exit 1; }
if [ -z "${MEH_RUNTIME:-}" ] && [ -f "$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp" ]; then
	export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"
fi
# MEH_RUNTIME selects source only for the frozen bootstrap compiler. Stage 2
# follows its normal standard-library/provider discovery; report that below.
REPEATS="${REPEATS:-5}"
TIMEOUT_S="${TIMEOUT_S:-60}"
if command -v nproc >/dev/null 2>&1; then
	PROCS="${PROCS:-$(nproc)}"
else
	PROCS="${PROCS:-$(sysctl -n hw.ncpu 2>/dev/null || true)}"
	[ -n "$PROCS" ] || PROCS=1
fi
export GOMAXPROCS="$PROCS"
export MEHPROCS="$PROCS"

measure() {
	local output real rss rc command_name
	command_name="${1##*/}"
	output="$(mktemp "${TMPDIR:-/tmp}/meh-coro-output.XXXXXX")" || return 1
	perl -e 'alarm shift; exec @ARGV' "$TIMEOUT_S" "$@" >"$output" 2>&1
	rc=$?
	if [ "$rc" -ne 0 ]; then
		echo "benchmark: $* exited with status $rc" >&2
		sed -n '1,12p' "$output" >&2
		rm -f "$output"
		return "$rc"
	fi
	real="$(awk '$1 == "bench_time_ns" {print $2; exit}' "$output")"
	rss="$(awk '$1 == "bench_peak_rss_bytes" {print $2; exit}' "$output")"
	if [ -z "$real" ]; then
		echo "benchmark: $* did not report bench_time_ns" >&2
		sed -n '1,12p' "$output" >&2
		rm -f "$output"
		return 1
	fi
	if [ "${MEH_CORO_STATS:-0}" != "0" ]; then
		awk -v command="$command_name" '/^meh coro stats:/ {print command ": " $0}' "$output" >&2
	fi
	if [ -z "$rss" ]; then
		echo "benchmark: $* did not report bench_peak_rss_bytes" >&2
		rm -f "$output"
		return 1
	fi
	rm -f "$output"
	printf '%s %s' "$real" "$rss"
}

progress() {
	local message="$1"
	if [ -t 2 ]; then
		printf '\r\033[K%s' "$message" >&2
	fi
}

progress_done() {
	if [ -t 2 ]; then
		printf '\r\033[K' >&2
	fi
}

format_duration_ns() {
	awk -v ns="$1" 'BEGIN { if (ns < 1000000) printf "%dns", ns; else printf "%.3fms", ns / 1000000 }'
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# Keep this run's cache isolated unless the caller supplies one explicitly.
if [ -z "${MEH_CACHE_DIR:-}" ]; then
	export MEH_CACHE_DIR="$TMP/cache"
fi

diagnostics=(poolcold poolwake)
workloads=(spawnwarm fanout mass pingpong select depth spawnburst spawnlocal)
policies=("warm published" "warm published" "configured" "configured" "configured" "configured" "local burst" "single local")

comparison_header() {
	printf "%-10s %-16s %11s %11s %9s %9s\n" "bench" "worker policy" "meh" "go" "speed x" "mem x"
	echo "------------------------------------------------------------------------"
}

diagnostic_header() {
	printf "%-10s %-16s %11s %11s\n" "diagnostic" "worker policy" "meh" "meh (MB)"
	echo "------------------------------------------------------"
}

build_silently() {
	local label="$1" output="$TMP/build-output"
	shift
	if "$@" >"$output" 2>&1; then
		return 0
	fi
	echo "build failed: $label" >&2
	sed -n '1,160p' "$output" >&2
	return 1
}

build_go() {
	( cd "$DIR/go" && "$GO_BIN" build "$@" )
}

meh_build_args=()
if [ "${FIXED_WORKERS:-0}" = 1 ]; then
	meh_build_args=(--workers "$PROCS")
fi
if [ -n "${OPT:-}" ]; then
	meh_build_args+=(-O "$OPT")
fi

run_comparative() {
	local name="$1" policy="$2" lang bin res status real rss repeat order
	local sorted speed mem mmb gmb
	local meh_median meh_p95 meh_maximum go_median go_p95 go_maximum
	local -a meh_times=() go_times=()
	local meh_peak="" go_peak="" meh_ok=1 go_ok=1

	build_silently "meh/$name.meh" "$MEHC" build "$DIR/meh/$name.meh" -o "$TMP/${name}_meh" --force \
		${meh_build_args[@]+"${meh_build_args[@]}"} \
		|| return 1
	build_silently "go/$name" build_go -o "$TMP/${name}_go" "./$name" \
		|| return 1

	meh_times=()
	go_times=()
	for repeat in $(seq 1 "$REPEATS"); do
		if ((repeat % 2)); then
			order="meh go"
		else
			order="go meh"
		fi
		for lang in $order; do
			bin="$TMP/${name}_${lang}"
			progress "running ${name} (${lang}, ${repeat}/${REPEATS})"
			res="$(measure "$bin")"
			status=$?
			if [ "$status" -ne 0 ]; then
				progress_done
				echo "  ${name}_${lang}: FAILED (exit $status)"
				if [ "$lang" = meh ]; then meh_ok=0; else go_ok=0; fi
				continue
			fi
			progress_done
			real="${res% *}"
			rss="${res##* }"
			if [ -z "$real" ]; then
				echo "  ${name}_${lang}: FAILED (no timing)"
				if [ "$lang" = meh ]; then meh_ok=0; else go_ok=0; fi
				continue
			fi
			if [ "$lang" = meh ]; then
				meh_times+=("$real")
				[ -z "$meh_peak" ] && meh_peak="$rss" || meh_peak="$(awk -v a="$meh_peak" -v b="$rss" 'BEGIN{print (a>b?a:b)}')"
			else
				go_times+=("$real")
				[ -z "$go_peak" ] && go_peak="$rss" || go_peak="$(awk -v a="$go_peak" -v b="$rss" 'BEGIN{print (a>b?a:b)}')"
			fi
		done
	done

	if [ "${#meh_times[@]}" -gt 0 ]; then
		sorted="$(printf '%s\n' "${meh_times[@]}" | sort -n)"
		read -r meh_median meh_p95 meh_maximum <<<"$(printf '%s\n' "$sorted" | awk '{v[NR]=$1} END {i=int(NR*0.95); if (i < NR*0.95) i++; if (i<1) i=1; if (NR % 2) median=v[(NR+1)/2]; else median=(v[NR/2]+v[NR/2+1])/2; print median, v[i], v[NR]}')"
	else
		meh_median=9223372036854775807; meh_p95="$meh_median"; meh_maximum="$meh_median"
	fi
	if [ "${#go_times[@]}" -gt 0 ]; then
		sorted="$(printf '%s\n' "${go_times[@]}" | sort -n)"
		read -r go_median go_p95 go_maximum <<<"$(printf '%s\n' "$sorted" | awk '{v[NR]=$1} END {i=int(NR*0.95); if (i < NR*0.95) i++; if (i<1) i=1; if (NR % 2) median=v[(NR+1)/2]; else median=(v[NR/2]+v[NR/2+1])/2; print median, v[i], v[NR]}')"
	else
		go_median=9223372036854775807; go_p95="$go_median"; go_maximum="$go_median"
	fi

	if [ "$meh_ok" = 0 ] || [ "$go_ok" = 0 ]; then
		printf "%-10s %-16s %11s %11s %9s %9s\n" "$name" "$policy" FAIL FAIL - -
		return 0
	fi
	speed="$(awk -v a="$meh_median" -v b="$go_median" 'BEGIN{if (b>0) printf "%.2f", a/b; else print "-"}')"
	mem="$(awk -v a="$meh_peak" -v b="$go_peak" 'BEGIN{if (b>0) printf "%.2f", a/b; else print "-"}')"
	mmb="$(awk -v a="$meh_peak" 'BEGIN{printf "%.0f", a/1048576}')"
	gmb="$(awk -v a="$go_peak" 'BEGIN{printf "%.0f", a/1048576}')"
	printf "%-10s %-16s %11s %11s %9s %9s\n" "$name" "$policy" "$(format_duration_ns "$meh_median")" "$(format_duration_ns "$go_median")" "$speed" "$mem"
	printf "  p95/max: meh %s/%s, go %s/%s; peak RSS: meh %s MB, go %s MB\n" \
		"$(format_duration_ns "$meh_p95")" "$(format_duration_ns "$meh_maximum")" \
		"$(format_duration_ns "$go_p95")" "$(format_duration_ns "$go_maximum")" "$mmb" "$gmb"
}

run_diagnostic() {
	local name="$1" res status rss peak=0 median mb repeat
	local -a times=()
	build_silently "meh/$name.meh" "$MEHC" build "$DIR/meh/$name.meh" -o "$TMP/${name}_meh" --force \
		${meh_build_args[@]+"${meh_build_args[@]}"} \
		|| return 1
	for repeat in $(seq 1 "$REPEATS"); do
		progress "running ${name} (meh, ${repeat}/${REPEATS})"
		res="$(measure "$TMP/${name}_meh")"
		status=$?
		if [ "$status" -ne 0 ]; then
			progress_done
			echo "${name}: FAILED"
			return 1
		fi
		progress_done
		times+=("${res% *}")
		rss="${res##* }"
		[ "$rss" -gt "$peak" ] && peak="$rss"
	done
	median="$(printf '%s\n' "${times[@]}" | sort -n | awk '{v[NR]=$1} END {if (NR % 2) print v[(NR+1)/2]; else print (v[NR/2]+v[NR/2+1])/2}')"
	mb="$(awk -v a="$peak" 'BEGIN{printf "%.0f", a/1048576}')"
	printf "%-10s %-16s %11s %11s\n" "$name" "configured pool" "$(format_duration_ns "$median")" "$mb"
}

comparison_header
for wi in "${!workloads[@]}"; do
	run_comparative "${workloads[$wi]}" "${policies[$wi]}" || exit 1
done
echo
diagnostic_header
for name in "${diagnostics[@]}"; do
	run_diagnostic "$name" || exit 1
done
echo
mehver="$(bench_compiler_version "$MEHC")"
echo "mehc: $MEHC ($mehver)"
shasum -a 256 "$MEHC"
echo "backend selector: ${MEH_BACKEND:-default}; stdlib/providers: compiler discovery"
echo "runtime library override: ${MEH_RUNTIME_LIB:-none}"
echo "go:   $("${GO_BIN}" version)"
echo "host: $(uname -srm) ($PROCS procs)"
