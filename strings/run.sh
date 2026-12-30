#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Benchmarks the string stdlib hotspots: concat, split, replace, byte scan and
# join. Each workload is timed with /usr/bin/time -l (wall clock + peak RSS);
# the best of REPEATS runs is reported.
#
# Usage:
#   ./run.sh                 # defaults: 3 repeats
#   REPEATS=5 ./run.sh       # more repeats for stable timing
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

workloads=(concat split replace scan join repeat)

meh_build_args=()
if [ -n "$MEMORY" ]; then
	meh_build_args+=(--memory "$MEMORY")
fi
echo "== building =="
for name in "${workloads[@]}"; do
	"$MEH" build "$DIR/meh/$name.meh" -o "$TMP/$name" --force \
		${meh_build_args[@]+"${meh_build_args[@]}"} \
		|| { echo "build failed: $name.meh"; exit 1; }
done

echo "== running (${REPEATS} repeats) =="
declare -a b_real b_rss b_ok
idx=0
for name in "${workloads[@]}"; do
	bin="$TMP/$name"
	best=9223372036854775807
	peak=0
	ok=1
	for r in $(seq 1 "$REPEATS"); do
		stats="$( { /usr/bin/time -l "$bin" >/dev/null; } 2>&1 )"
		status=$?
		real="$(printf '%s\n' "$stats" | awk '/ real /{printf "%.0f", $1 * 1000000000}')"
		rss="$(printf '%s\n' "$stats" | awk '/maximum resident/{print $1}')"
		# macOS /usr/bin/time can return non-zero when its optional sysctl
		# lookup is unavailable even though the workload itself succeeded.
		# Accept that one host-metrics warning, but still reject a real child
		# failure.
		if [ "$status" -ne 0 ] && ! printf '%s\n' "$stats" | grep -q 'time: sysctl .*Operation not permitted'; then
			echo "  $name: FAILED (exit $status)"
			ok=0
			break
		fi
		if [ -z "$real" ]; then
			echo "  $name: FAILED (missing timing)"
			ok=0
			break
		fi
		# Some restricted macOS environments expose elapsed time but deny the
		# optional resident-size query. Keep the workload result valid and report
		# zero RSS in that case.
		if [ -z "$rss" ]; then rss=0; fi
		best="$(awk -v a="$best" -v b="$real" 'BEGIN{print (a<b?a:b)}')"
		peak="$(awk -v a="$peak" -v b="$rss" 'BEGIN{print (a>b?a:b)}')"
	done
	b_real[$idx]="$best"; b_rss[$idx]="$peak"; b_ok[$idx]="$ok"; idx=$((idx+1))
done

echo
printf "%-10s %11s %11s\n" "bench" "best" "peak (MB)"
echo "-------------------------------------------"
idx=0
for name in "${workloads[@]}"; do
	real="${b_real[$idx]}"; rss="${b_rss[$idx]}"; ok="${b_ok[$idx]}"; idx=$((idx+1))
	if [ "$ok" = "0" ]; then
		printf "%-10s %11s %11s\n" "$name" "FAIL" "FAIL"
		continue
	fi
	mb="$(awk -v a="$rss" 'BEGIN{printf "%.0f", a/1048576}')"
	printf "%-10s %11s %11s\n" "$name" "$(format_duration_ns "$real")" "$mb"
done
echo
echo "mehc: $($MEH version 2>/dev/null | head -1)"
host="$(sysctl -n machdep.cpu.brand_string 2>/dev/null || true)"
echo "host: ${host:-unknown}"
