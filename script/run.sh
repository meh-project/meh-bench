#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Benchmarks the script interpreter against compiled execution on identical
# work. Each probe is timed with /usr/bin/time (wall clock + peak RSS); the
# best of REPEATS runs is reported.
#
# Usage:
#   ./run.sh
#   REPEATS=5 MEH=/path/to/mehc ./run.sh
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-mehc}"
REPEATS="${REPEATS:-3}"
LINES="${LINES:-4096}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
bench_report_compiler "meh" "$MEHC"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/meh-script-bench.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

# run_metrics runs a command and prints "<best-real-ns> <peak-rss-kb>".
run_metrics() {
	local best=999999999999999
	local peak=0
	local real rss
	for _ in $(seq 1 "$REPEATS"); do
		real=""
		rss=""
		if /usr/bin/time -l true >/dev/null 2>&1; then
			stats="$( { /usr/bin/time -l "$@" >/dev/null; } 2>&1 )"
			real="$(printf '%s\n' "$stats" | awk '/ real /{printf "%.0f", $1 * 1000000000}')"
			rss="$(printf '%s\n' "$stats" | awk '/maximum resident set size/{print $1}')"
		elif /usr/bin/time -v true >/dev/null 2>&1; then
			stats="$( { /usr/bin/time -v "$@" >/dev/null; } 2>&1 )"
			real="$(printf '%s\n' "$stats" | awk -F': ' '/Elapsed \(wall clock\)/{split($2,t,":"); printf "%.0f", (t[1]*3600+t[2]*60+t[3]) * 1000000000}')"
			rss="$(printf '%s\n' "$stats" | awk -F': ' '/Maximum resident set size/{print $2 * 1024}')"
		else
			return 1
		fi
		if [ -z "$real" ]; then return 1; fi
		if [ -z "$rss" ]; then rss=0; fi
		best="$(awk -v a="$best" -v b="$real" 'BEGIN{print (a<b?a:b)}')"
		peak="$(awk -v a="$peak" -v b="$rss" 'BEGIN{print (a>b?a:b)}')"
	done
	printf '%s %s\n' "$best" "$peak"
}

format_ms() {
	awk -v ns="$1" 'BEGIN{printf "%.1fms", ns / 1000000}'
}

format_mb() {
	awk -v bytes="$1" 'BEGIN{printf "%.1f MB", bytes / 1048576}'
}

echo "== building =="
( cd "$ROOT" && "$MEHC" build "$DIR/probe.meh" -o "$TMP/probe" --force >/dev/null ) || {
	echo "build failed"; exit 1
}

input="$TMP/input.txt"
awk -v lines="$LINES" 'BEGIN { alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; for (i = 0; i < lines; i++) { line = ""; for (j = 0; j < 63; j++) line = line substr(alphabet, (i * 7 + j) % 64 + 1, 1); print line } }' >"$input"

modes=(read lines scan byteat reader)
echo "== running (${REPEATS} repeats, input $(wc -c <"$input" | tr -d ' ') bytes) =="
printf "%-8s %14s %12s   %14s %12s\n" "mode" "interpreted" "peak" "compiled" "peak"
for mode in "${modes[@]}"; do
	i_metrics="$(SCRIPT_BENCH_MODE="$mode" SCRIPT_BENCH_INPUT="$input" run_metrics env "SCRIPT_BENCH_MODE=$mode" "SCRIPT_BENCH_INPUT=$input" "$MEHC" script "$DIR/probe.meh")" || true
	c_metrics="$(run_metrics env "SCRIPT_BENCH_MODE=$mode" "SCRIPT_BENCH_INPUT=$input" "$TMP/probe")" || true
	i_real="${i_metrics%% *}"; i_rss="${i_metrics##* }"
	c_real="${c_metrics%% *}"; c_rss="${c_metrics##* }"
	printf "%-8s %14s %12s   %14s %12s\n" "$mode" "$(format_ms "$i_real")" "$(format_mb "$i_rss")" "$(format_ms "$c_real")" "$(format_mb "$c_rss")"
done
