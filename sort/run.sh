#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Compare Meh sorting algorithms on identical deterministic integer inputs.
#
# Usage:
#   bench/sort/run.sh
#   REPEATS=5 MEH_SORT_SIZE=50000 MEH_SORT_PATTERN=runs bench/sort/run.sh
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-mehc}"
REPEATS="${REPEATS:-5}"
MEMORY="${MEMORY:-}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
bench_report_compiler "meh" "$MEHC"

if ! [[ "$REPEATS" =~ ^[1-9][0-9]*$ ]]; then
	echo "REPEATS must be a positive integer" >&2
	exit 2
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/meh-sort-bench.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
BIN="$TMP/sort-profile"

meh_build_args=(--opt=balanced)
if [ -n "$MEMORY" ]; then
	meh_build_args+=(--memory "$MEMORY")
fi
(
	cd "$ROOT"
	MEH_CACHE_DIR="${MEH_CACHE_DIR:-$TMP/cache}" \
		"$MEHC" build "$DIR/profile.meh" "${meh_build_args[@]}" -o "$BIN" --force >/dev/null
)

for run in $(seq 1 "$REPEATS"); do
	"$BIN" >"$TMP/run-$run"
done

header="$(head -n 1 "$TMP/run-1")"
printf '== %s ==\n' "$header"
printf '%-22s %14s\n' "method" "median"
printf '%-22s %14s\n' "----------------------" "--------------"
for method in $(awk -F'[ =]' '/^method=/{print $2}' "$TMP/run-1"); do
	median="$(awk -F'[ =]' -v method="$method" '$1 == "method" && $2 == method {print $4}' "$TMP"/run-* | sort -n | awk '{values[NR] = $1} END {if (NR % 2) print values[(NR + 1) / 2]; else print int((values[NR / 2] + values[NR / 2 + 1]) / 2)}')"
	if [ "$median" -lt 1000000 ]; then
		formatted="${median}ns"
	else
		formatted="$(awk -v ns="$median" 'BEGIN {printf "%.3fms", ns / 1000000}')"
	fi
	printf '%-22s %14s\n' "$method" "$formatted"
done

printf '\nrepeats: %s\n' "$REPEATS"
printf 'Set MEH_SORT_SIZE, MEH_SORT_ITERS and MEH_SORT_PATTERN (random, runs, reversed).\n'
