#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Build and measure the deterministic gzip profiling workload.
#
# Usage:
#   ./run.sh
#   REPEATS=5 MEH_GZIP_SIZE=16777216 ./run.sh
set -euo pipefail

format_duration_ns() {
	awk -v ns="$1" 'BEGIN { if (ns < 1000000) printf "%dns", ns; else printf "%.3fms", ns / 1000000 }'
}

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-mehc}"
REPEATS="${REPEATS:-3}"
MEMORY="${MEMORY:-}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
bench_report_compiler "meh" "$MEHC"

if ! [[ "$REPEATS" =~ ^[1-9][0-9]*$ ]]; then
	echo "REPEATS must be a positive integer" >&2
	exit 2
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/meh-gzip-profile.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
BIN="$TMP/gzip-profile"

meh_build_args=()
if [ -n "$MEMORY" ]; then
	meh_build_args+=(--memory "$MEMORY")
fi
echo "== building =="
(
	cd "$ROOT"
	MEH_CACHE_DIR="${MEH_CACHE_DIR:-$TMP/cache}" \
	"$MEHC" build "$DIR/profile.meh" -o "$BIN" --profile-symbols --force \
		${meh_build_args[@]+"${meh_build_args[@]}"}
)

run_mode() {
	local mode="$1"
	local best=9223372036854775807
	local peak=0
	local summary=""
	local run=1

	while [ "$run" -le "$REPEATS" ]; do
		local stats
		local time_status=0
		if stats="$(
			{
				MEH_GZIP_MODE="$mode" \
				MEH_GZIP_SIZE="${MEH_GZIP_SIZE:-8388608}" \
				MEH_GZIP_ITERS="${MEH_GZIP_ITERS:-1}" \
				/usr/bin/time -l "$BIN"
			} 2>&1
		)"; then
			:
		else
			time_status=$?
		fi

		local line
		line="$(printf '%s\n' "$stats" | awk '/^gzip-profile /{print; exit}')"
		if [ -z "$line" ]; then
			echo "$stats" >&2
			echo "$mode: missing workload result" >&2
			exit 1
		fi
		local elapsed
		elapsed="$(printf '%s\n' "$line" | awk '{for (i=1;i<=NF;i++) if ($i ~ /^elapsed_ns=/) {sub("elapsed_ns=", "", $i); print $i}}')"
		local rss
		rss="$(printf '%s\n' "$stats" | awk '/maximum resident set size/{print $1; exit} /Maximum resident set size/{print $NF * 1024; exit}')"
		if [ -z "$rss" ]; then
			rss=0
		fi
		if [ "$time_status" -ne 0 ]; then
			if ! printf '%s\n' "$stats" | grep -q 'time: sysctl .*Operation not permitted'; then
				echo "$stats" >&2
				echo "$mode: workload failed under /usr/bin/time" >&2
				exit 1
			fi
			echo "$mode: warning: /usr/bin/time could not report all host metrics" >&2
		fi
		[ -n "$elapsed" ] || { echo "$mode: missing elapsed time" >&2; exit 1; }
		if [ "$elapsed" -lt "$best" ]; then
			best="$elapsed"
			summary="$line"
		fi
		if [ "$rss" -gt "$peak" ]; then
			peak="$rss"
		fi
		run=$((run + 1))
	done

	local kib
	kib=unknown
	if [ "$peak" -gt 0 ]; then
		kib="$(awk -v value="$peak" 'BEGIN{printf "%.2f", value/1024}')"
	fi
	printf '%-12s best_elapsed=%s best_elapsed_ns=%s peak_rss_kib=%s %s\n' "$mode" "$(format_duration_ns "$best")" "$best" "$kib" "$summary"
}

echo "== running (${REPEATS} repeats) =="
run_mode compress
run_mode decompress
echo
echo "Set MEH_GZIP_SIZE and MEH_GZIP_ITERS to change the workload."
