#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Measures cold mehk graph generation through the stage-2 interpreter. This is
# observational only: it is deliberately not registered as a test because host
# load varies.
#
# Usage:
#   ./run.sh
#   REPEATS=5 MEH=/path/to/mehc ./run.sh
set -uo pipefail

format_duration_ns() {
	awk -v ns="$1" 'BEGIN { if (ns < 1000000) printf "%dns", ns; else printf "%.3fms", ns / 1000000 }'
}

MEH="${MEH:-mehc}"
REPEATS="${REPEATS:-3}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEH
bench_report_compiler "meh" "$MEH"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PROJECT="$TMP/project"
mkdir -p "$PROJECT"
printf '%s\n' \
	'@inc mehk' \
	'' \
	'fn targets() {' \
	$'\tproject = mehk.Project("example.com/mehk-cold")' \
	$'\ttarget = project.Binary("mehk-cold")' \
	$'\ttarget.Source("main.meh")' \
	$'\ttarget.Optimisation("release", "balanced")' \
	$'\tmehk.AddProject(project)' \
	'}' >"$PROJECT/mehkfile"

printf 'fn main() {}\n' >"$PROJECT/main.meh"

timed_run_once() {
	local cache="$1"
	/usr/bin/time -p env MEH_RUNTIME="$MEH_RUNTIME" \
		MEH_CACHE_DIR="$cache" MEHK_TEST_GRAPH_ONLY=1 \
		"$MEH" build "$PROJECT" --force
}

best_time() {
	local best=9223372036854775807
	local r cache stats status real
	for r in $(seq 1 "$REPEATS"); do
		cache="$TMP/cache-$r"
		stats="$(timed_run_once "$cache" 2>&1 >/dev/null)"
		status=$?
		real="$(printf '%s\n' "$stats" | awk '$1 == "real" {printf "%.0f", $2 * 1000000000}')"
		if [ "$status" -ne 0 ]; then
			printf '%s\n' "$stats" >&2
			return 1
		fi
		[ -n "$real" ] || { echo "error: timing command produced no elapsed time" >&2; return 1; }
		best="$(awk -v a="$best" -v b="$real" 'BEGIN { print (a < b ? a : b) }')"
	done
	printf '%s' "$best"
}

echo "== cold mehk graph generation (${REPEATS} repeats) =="
script="$(best_time)" || exit 1

echo
printf "%-22s %11s\n" "path" "best"
echo "----------------------------------"
printf "%-22s %11s\n" "interpreted" "$(format_duration_ns "$script")"
