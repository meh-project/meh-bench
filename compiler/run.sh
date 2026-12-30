#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Times the compiler itself: a clean single-file build (full parse, sema,
# codegen and link) and the fingerprint cache fast path on an unchanged
# rebuild. Timed with POSIX /usr/bin/time -p; the best of REPEATS runs is
# reported on both macOS and Linux.
#
# Usage:
#   ./run.sh                 # defaults: 3 repeats
#   REPEATS=5 ./run.sh
#   MEH=/path/to/meh ./run.sh
set -uo pipefail

format_duration_ns() {
	awk -v ns="$1" 'BEGIN { if (ns < 1000000) printf "%dns", ns; else printf "%.3fms", ns / 1000000 }'
}

DIR="$(cd "$(dirname "$0")" && pwd)"
MEH="${MEH:-mehc}"
REPEATS="${REPEATS:-3}"
MEMORY="${MEMORY:-}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEH
bench_report_compiler "meh" "$MEH"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

SRC="$DIR/workload.meh"
OUT="$TMP/workload"

best_time() {
	local best=9223372036854775807
	for r in $(seq 1 "$REPEATS"); do
		stats="$("$@" 2>&1 >/dev/null)"
		status=$?
		real="$(printf '%s\n' "$stats" | awk '$1 == "real" {printf "%.0f", $2 * 1000000000}')"
		if [ "$status" -ne 0 ]; then
			printf '%s\n' "$stats" >&2
			return 1
		fi
		[ -n "$real" ] || { echo "error: timing command produced no elapsed time" >&2; return 1; }
		best="$(awk -v a="$best" -v b="$real" 'BEGIN{print (a<b?a:b)}')"
	done
	printf '%s' "$best"
}

meh_build_args=()
if [ -n "$MEMORY" ]; then
	meh_build_args+=(--memory "$MEMORY")
fi
echo "== clean build (${REPEATS} repeats) =="
clean="$(best_time /usr/bin/time -p "$MEH" build "$SRC" -o "$OUT" --force ${meh_build_args[@]+"${meh_build_args[@]}"})" || exit 1

echo "== cached no-op rebuild (${REPEATS} repeats) =="
cached="$(best_time /usr/bin/time -p "$MEH" build "$SRC" -o "$OUT" ${meh_build_args[@]+"${meh_build_args[@]}"})" || exit 1

echo
printf "%-22s %11s\n" "phase" "best"
echo "----------------------------------"
printf "%-22s %11s\n" "clean build" "$(format_duration_ns "$clean")"
printf "%-22s %11s\n" "cached no-op" "$(format_duration_ns "$cached")"
echo
echo "mehc: $($MEH version 2>/dev/null | head -1)"
host="$(sysctl -n machdep.cpu.brand_string 2>/dev/null || uname -sr 2>/dev/null || true)"
echo "host: ${host:-unknown}"
