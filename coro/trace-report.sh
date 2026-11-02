#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

if [[ $# -ne 1 ]]; then echo "usage: $0 trace" >&2; exit 2; fi
trace=$1
[[ -r $trace ]] || { echo "trace not readable: $trace" >&2; exit 1; }
tmp=$(mktemp -d "${TMPDIR:-/tmp}/meh-trace-report.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

awk -v park="$tmp/park" -v wake="$tmp/wake" '
$1 == "MEHCOROTRACE" { version=$2 }
$1 == "events" { events=$2 }
$1 == "sampled" { sampled=$2 }
$1 == "retained" { retained=$2 }
$1 == "sample_capacity" { capacity=$2 }
$1 == "sample_rate" { rate=$2 }
$1 == "dropped" { dropped=$2 }
$1 == "count" { count[$2]=$3 }
$1 == "latency" { latency[$2]=$3; latency_count[$2]=$4 }
$1 == "handoff" { handoff[$2]=$3 }
$1 == "event" {
	t=$2; kind=$3; coro=$4; thread=$5; value=$6
	if (kind == "park") { park_time[coro]=t; park_reason[coro]=value }
	else if (kind == "wake" && park_time[coro] != "") {
		print park_reason[coro], t-park_time[coro] > park
		wake_time[coro]=t; wake_thread[coro]=thread
		delete park_time[coro]; delete park_reason[coro]
	} else if (kind == "run" && wake_time[coro] != "") {
		print t-wake_time[coro], (thread == wake_thread[coro] ? "same" : "cross") > wake
		delete wake_time[coro]; delete wake_thread[coro]
	}
}
END {
	printf "trace version: %d\n", version + 0
	printf "events: %d\n", events + 0
	printf "run: %d, park: %d, wake: %d, done: %d, enqueue: %d\n", count["run"] + 0, count["park"] + 0, count["wake"] + 0, count["done"] + 0, count["enqueue"] + 0
	printf "sampled: %d, retained: %d/%d (rate 1/%d), dropped: %d\n", sampled + 0, retained + 0, capacity + 0, rate + 0, dropped + 0
	if (version < 3) {
		if (latency_count["park_ns"] > 0) printf "park-to-wake average: %.3fms\n", latency["park_ns"] / latency_count["park_ns"] / 1000000
		else print "park-to-wake average: n/a"
		if (latency_count["wake_ns"] > 0) printf "wake-to-run average: %.3fms\n", latency["wake_ns"] / latency_count["wake_ns"] / 1000000
		else print "wake-to-run average: n/a"
		printf "wake-to-run handoffs: same-thread %d, cross-thread %d\n", handoff["same_thread"] + 0, handoff["cross_thread"] + 0
	}
}' "$trace"

stats() {
	local label=$1 file=$2 field=$3
	if [[ ! -s $file ]]; then echo "$label: n/a"; return; fi
	cut -d' ' -f"$field" "$file" | sort -n | awk -v label="$label" '
		{ value[NR]=$1; total+=$1 }
		END {
			p50=int((NR-1)*0.50)+1; p95=int((NR-1)*0.95)+1
			printf "%s: mean %.3fms, p50 %.3fms, p95 %.3fms, maximum %.3fms (n=%d)\n", label, total/NR/1000000, value[p50]/1000000, value[p95]/1000000, value[NR]/1000000, NR
		}'
}

version=$(awk 'NR == 1 && $1 == "MEHCOROTRACE" { print $2 }' "$trace")
if (( ${version:-0} >= 3 )); then
	stats "park-to-wake" "$tmp/park" 2
	stats "wake-to-run" "$tmp/wake" 1
	if [[ -s $tmp/park ]]; then
		awk '{ count[$1]++ } END { printf "park reasons:"; for (reason in count) printf " %s=%d", reason, count[reason]; print "" }' "$tmp/park"
	else
		echo "park reasons: n/a"
	fi
	if [[ -s $tmp/wake ]]; then
		awk '{ count[$2]++ } END { printf "wake-to-run handoffs: same-thread %d, cross-thread %d\n", count["same"]+0, count["cross"]+0 }' "$tmp/wake"
	else
		echo "wake-to-run handoffs: same-thread 0, cross-thread 0"
	fi
fi
