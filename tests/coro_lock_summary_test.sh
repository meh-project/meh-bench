#!/usr/bin/env bash
set -euo pipefail
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MEH_COMPILER_ROOT=${MEH_COMPILER_ROOT:-$root/../meh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/meh-lock-summary.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/valid" <<'DATA'
MEHLOCKPROFILE 1
rate 128
untracked_hook_calls 0
clock_errors 0
lock aaaa kind=state acquisitions=100 failures=3 polls=9 wait_samples=2 wait_ns=30 wait_max_ns=20 hold_samples=2 hold_ns=14 hold_max_ns=8
lock bbbb kind=state acquisitions=50 failures=1 polls=5 wait_samples=1 wait_ns=50 wait_max_ns=50 hold_samples=1 hold_ns=7 hold_max_ns=7
lock cccc kind=arena acquisitions=1 failures=0 polls=0 wait_samples=0 wait_ns=0 wait_max_ns=0 hold_samples=0 hold_ns=0 hold_max_ns=0
end 3
DATA
aggregate() {
	awk -v workload=fanout -v workers=4 -v rate=128 -f "$root/coro/lock-summary.awk" "$1"
}
printf 'fanout\t4\t128\tstate\t2\t150\t4\t14\t3\t26.67\t50\t7.00\t8\nfanout\t4\t128\tarena\t1\t1\t0\t0\t0\tNA\tNA\tNA\tNA\n' > "$tmp/expected"
aggregate "$tmp/valid" > "$tmp/actual"
cmp "$tmp/expected" "$tmp/actual"
awk 'NR==1 {print "MEHLOCKPROFILE 2\nclock_source CLOCK_MONOTONIC_RAW\nclock_resolution_ns 1"; next} {print}' \
	"$tmp/valid" > "$tmp/version2"
aggregate "$tmp/version2" > "$tmp/actual"
cmp "$tmp/expected" "$tmp/actual"
sed 's/CLOCK_MONOTONIC_RAW/CLOCK_MONOTONIC/' "$tmp/version2" > "$tmp/portable"
aggregate "$tmp/portable" > "$tmp/actual"
cmp "$tmp/expected" "$tmp/actual"
for invalid in header rate overflow clock duplicate missing nonnumeric unpaired totals unknown truncated rowcount; do
	case $invalid in
		header) sed '1d' "$tmp/valid" > "$tmp/invalid" ;;
		rate) sed 's/rate 128/rate 1/' "$tmp/valid" > "$tmp/invalid" ;;
		overflow) sed 's/untracked_hook_calls 0/untracked_hook_calls 1/' "$tmp/valid" > "$tmp/invalid" ;;
		clock) sed 's/clock_errors 0/clock_errors 1/' "$tmp/valid" > "$tmp/invalid" ;;
		duplicate) cat "$tmp/valid" > "$tmp/invalid"; tail -1 "$tmp/valid" >> "$tmp/invalid" ;;
		missing) sed 's/ failures=3//' "$tmp/valid" > "$tmp/invalid" ;;
		nonnumeric) sed 's/failures=3/failures=nan/' "$tmp/valid" > "$tmp/invalid" ;;
		unpaired) sed 's/hold_samples=2/hold_samples=1/' "$tmp/valid" > "$tmp/invalid" ;;
		totals) sed 's/wait_ns=30/wait_ns=3000/' "$tmp/valid" > "$tmp/invalid" ;;
		unknown) sed 's/kind=state/kind=unknown/' "$tmp/valid" > "$tmp/invalid" ;;
		truncated) sed '$d' "$tmp/valid" > "$tmp/invalid" ;;
		rowcount) sed 's/end 3/end 2/' "$tmp/valid" > "$tmp/invalid" ;;
	esac
	if aggregate "$tmp/invalid" > "$tmp/rejected.stdout" 2> "$tmp/rejected.stderr"; then
		printf 'error: accepted invalid lock report: %s\n' "$invalid" >&2
		exit 1
	fi
	[[ ! -s $tmp/rejected.stdout && -s $tmp/rejected.stderr ]]
done
for invalid in version missing_source missing_resolution duplicate_source duplicate_resolution unknown_source zero_resolution negative_resolution fractional_resolution legacy_metadata; do
	case $invalid in
		version) sed 's/MEHLOCKPROFILE 2/MEHLOCKPROFILE 2.0/' "$tmp/version2" > "$tmp/invalid" ;;
		missing_source) sed '/^clock_source /d' "$tmp/version2" > "$tmp/invalid" ;;
		missing_resolution) sed '/^clock_resolution_ns /d' "$tmp/version2" > "$tmp/invalid" ;;
		duplicate_source) cat "$tmp/version2" > "$tmp/invalid"; echo 'clock_source CLOCK_MONOTONIC_RAW' >> "$tmp/invalid" ;;
		duplicate_resolution) cat "$tmp/version2" > "$tmp/invalid"; echo 'clock_resolution_ns 1' >> "$tmp/invalid" ;;
		unknown_source) sed 's/CLOCK_MONOTONIC_RAW/CLOCK_REALTIME/' "$tmp/version2" > "$tmp/invalid" ;;
		zero_resolution) sed 's/clock_resolution_ns 1/clock_resolution_ns 0/' "$tmp/version2" > "$tmp/invalid" ;;
		negative_resolution) sed 's/clock_resolution_ns 1/clock_resolution_ns -1/' "$tmp/version2" > "$tmp/invalid" ;;
		fractional_resolution) sed 's/clock_resolution_ns 1/clock_resolution_ns 1.0/' "$tmp/version2" > "$tmp/invalid" ;;
		legacy_metadata) sed 's/MEHLOCKPROFILE 2/MEHLOCKPROFILE 1/' "$tmp/version2" > "$tmp/invalid" ;;
	esac
	if aggregate "$tmp/invalid" > "$tmp/rejected.stdout" 2> "$tmp/rejected.stderr"; then
		printf 'error: accepted invalid clock metadata: %s\n' "$invalid" >&2
		exit 1
	fi
	[[ ! -s $tmp/rejected.stdout && -s $tmp/rejected.stderr ]]
done
printf 'lock summary: weighted means, unavailable samples and invalid report rejection pass\n'
