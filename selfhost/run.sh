#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Self-hosting correctness and reproducibility bench.
#
# Builds mehc three times with the previous Meh-built compiler. The second and
# third outputs must have identical build content; Mach-O linker metadata is
# normalised because its UUID and ad-hoc signature vary between output paths.
# The runner also reports clean-cache self-build phase times (best and median).
set -euo pipefail

format_duration_ns() {
	awk -v ns="$1" 'BEGIN { if (ns < 1000000) printf "%dns", ns; else printf "%.3fms", ns / 1000000 }'
}

MEHC="${MEHC:-mehc}"
REPEATS="${REPEATS:-5}"
MEMORY="${MEMORY:-arena}"
export MEH_SELFHOST_STATIC="${MEH_SELFHOST_STATIC:-1}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
bench_report_compiler "seed" "$MEHC"

TMP="$(mktemp -d)"
SELFHOST_SCRIPTS_DIR="$ROOT/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
# Keep logs even when the gate fails; remove only disposable build caches.
trap 'rm -rf "$TMP"/*-cache "$TMP"/sample-*/*-cache; echo "self-host logs: $TMP"' EXIT
selfhost_verify "$ROOT" "$MEHC" "$TMP"
unset MEH_RUNTIME MEH_RUNTIME_LIB

measure_builds() {
	local compiler="$1"
	local mode="$2"
	local sample
	local timings="$TMP/timings-$mode"
	local cache trace status
	: >"$timings"
	for sample in $(seq 1 "$REPEATS"); do
		mkdir -p "$TMP/sample-$sample"
		cache="$TMP/sample-$sample/$mode-cache"
		trace="$TMP/sample-$sample/$mode-trace"
		if [ "$mode" = "warm" ]; then
			MEH_CACHE_DIR="$cache" "$compiler" build "$ROOT/mehc/" \
				--stdlib "$ROOT/stdlib" --static-runtime --static-stdlib \
				--opt=balanced --memory "$MEMORY" \
				-o "$TMP/sample-$sample/warm-prime" --force \
				2>"$TMP/sample-$sample/warm-prime-trace" >/dev/null
			status=$?
			if [ "$status" -ne 0 ]; then
				cat "$TMP/sample-$sample/warm-prime-trace" >&2
				return 1
			fi
		fi
		MEH_CACHE_DIR="$cache" \
			"$compiler" build "$ROOT/mehc/" \
			--stdlib "$ROOT/stdlib" --static-runtime --static-stdlib \
			--opt=balanced --memory "$MEMORY" --trace-phases \
			-o "$TMP/sample-$sample/$mode-mehc" --force \
			2>"$trace" >/dev/null
		status=$?
		if [ "$status" -ne 0 ]; then
			cat "$trace" >&2
			return 1
		fi
		if ! awk -v format=numeric -f "$MEH_BENCH_ROOT/selfhost/phase-summary.awk" "$trace" >>"$timings"; then
			echo "error: could not summarise phase trace $trace" >&2
			return 1
		fi
	done
}

report_timing() {
	local timings="$1"
	local column="$2"
	local label="$3"
	local values best median
	values="$(awk -v column="$column" '{ print $column }' "$timings" | sort -n)"
	best="$(printf '%s\n' "$values" | head -1)"
	median="$(printf '%s\n' "$values" | awk '{ value[NR] = $1 } END { print value[int((NR + 1) / 2)] }')"
	printf "%-32s %-12s %s\n" "$label" "$(format_duration_ns "$best")" "$(format_duration_ns "$median")"
}

if [ "${MEH_SELFHOST_SKIP_TIMING:-0}" = "1" ]; then
	echo "timing: skipped"
	exit 0
fi

echo
for mode in cold warm; do
	if [ "$mode" = "cold" ]; then
		echo "== clean-cache self-build timing ($REPEATS samples) =="
	else
		echo
		echo "== warm-cache self-build timing ($REPEATS samples) =="
	fi
	measure_builds "$TMP/first" "$mode" || exit 1
	printf "%-32s %-12s %s\n" "phase" "best" "median"
	report_timing "$TMP/timings-$mode" 1 "phase span"
	report_timing "$TMP/timings-$mode" 2 "dependency prep"
	report_timing "$TMP/timings-$mode" 3 "analysis (exclusive)"
	report_timing "$TMP/timings-$mode" 4 "reachability"
	report_timing "$TMP/timings-$mode" 5 "validation"
	report_timing "$TMP/timings-$mode" 6 "target IR (inclusive)"
	report_timing "$TMP/timings-$mode" 7 "runtime IR (inclusive)"
	report_timing "$TMP/timings-$mode" 8 "optimisation + partition"
	report_timing "$TMP/timings-$mode" 9 "code emission"
	report_timing "$TMP/timings-$mode" 10 "assembler"
	report_timing "$TMP/timings-$mode" 11 "native sources"
	report_timing "$TMP/timings-$mode" 12 "linking"
	report_timing "$TMP/timings-$mode" 13 "finalise"
done
echo
echo "== traced sizes (last sample) =="
awk '$1 == "MEH_METRIC" { value[$NF] = $2; unit[$NF] = $3 } END { for (name in value) print name, value[name], unit[name] }' \
	"$TMP/sample-$REPEATS/warm-trace" | sort
echo
echo "mehc: $("$TMP/first" version 2>/dev/null | head -1)"
host="$(sysctl -n machdep.cpu.brand_string 2>/dev/null || uname -sr 2>/dev/null || true)"
echo "host: ${host:-unknown}"
