#!/usr/bin/env bash
set -euo pipefail

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MEH_COMPILER_ROOT=${MEH_COMPILER_ROOT:-$root/../meh}
helper="$root/selfhost/phase-summary.awk"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/meh-phase-summary.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

cat >"$tmp/nested.trace" <<'TRACE'
MEH_PHASE BEGIN 0ms /src/main.meh source-load
MEH_PHASE END 1ms 1ms ok /src/main.meh source-load
MEH_PHASE BEGIN 1ms /src/main.meh analyse
MEH_PHASE BEGIN 2ms /src/main.meh module-load
MEH_PHASE END 5ms 3ms ok /src/main.meh module-load
MEH_PHASE BEGIN 5ms /src/main.meh resolve
MEH_PHASE END 7ms 2ms ok /src/main.meh resolve
MEH_PHASE END 21ms 20ms ok /src/main.meh analyse
MEH_PHASE BEGIN 21ms /out/main ir
MEH_PHASE BEGIN 22ms /out/main ir-functions
MEH_PHASE END 31ms 9ms ok /out/main ir-functions
MEH_PHASE BEGIN 31ms /out/main ir-top-level
MEH_PHASE END 33ms 2ms ok /out/main ir-top-level
MEH_PHASE END 36ms 15ms ok /out/main ir
MEH_PHASE BEGIN 36ms /cache/runtime-static/x.meh analyse
MEH_PHASE BEGIN 37ms /cache/runtime-static/x.meh module-load
MEH_PHASE END 39ms 2ms ok /cache/runtime-static/x.meh module-load
MEH_PHASE BEGIN 39ms /cache/runtime-static/x.meh resolve
MEH_PHASE END 40ms 1ms ok /cache/runtime-static/x.meh resolve
MEH_PHASE END 46ms 10ms ok /cache/runtime-static/x.meh analyse
MEH_PHASE BEGIN 46ms /cache/runtime-static/x.meh ir
MEH_PHASE BEGIN 47ms /cache/runtime-static/x.meh ir-functions
MEH_PHASE END 50ms 3ms ok /cache/runtime-static/x.meh ir-functions
MEH_PHASE END 54ms 8ms ok /cache/runtime-static/x.meh ir
MEH_PHASE BEGIN 54ms /out/main arm64-reachability
MEH_PHASE END 58ms 4ms ok /out/main arm64-reachability
MEH_PHASE BEGIN 58ms /out/main link
MEH_PHASE END 60ms 2ms ok /out/main link
MEH_PHASE BEGIN 60ms /out/main opt
MEH_PHASE END 65ms 5ms error /out/main opt
TRACE

sed '$d' "$tmp/nested.trace" | sed '$d' >"$tmp/clean.trace"
numeric="$(awk -v format=numeric -f "$helper" "$tmp/clean.trace")"
expected='60000000 9000000 22000000 4000000 0 15000000 8000000 0 0 0 0 2000000 0'
[ "$numeric" = "$expected" ] || {
	printf 'unexpected numeric row:\n%s\nexpected:\n%s\n' "$numeric" "$expected" >&2
	exit 1
}

if awk -v format=numeric -f "$helper" "$tmp/nested.trace" >"$tmp/failed-numeric.out" 2>"$tmp/failed-numeric.err"; then
	echo 'phase-summary emitted numeric totals for a trace with failed phases' >&2
	exit 1
fi
[ ! -s "$tmp/failed-numeric.out" ]
grep -Fq 'numeric output requires a trace with no failed phases (failed=1)' "$tmp/failed-numeric.err"

awk -f "$helper" "$tmp/nested.trace" >"$tmp/human.out"
grep -Fq 'phase span: 65ms (timestamp extent, not wall-clock build time)' "$tmp/human.out"
grep -Fq 'successful exclusive phases: 60ms; phase-span remainder: 5ms' "$tmp/human.out"
grep -Fq 'paired failed phases: 1' "$tmp/human.out"
grep -Fq 'target analysis: inclusive=20ms exclusive=15ms' "$tmp/human.out"
grep -Fq 'runtime-static analysis: inclusive=10ms exclusive=7ms' "$tmp/human.out"
grep -Fq 'target IR: inclusive=15ms exclusive=4ms' "$tmp/human.out"
grep -Fq 'runtime-static IR: inclusive=8ms exclusive=5ms' "$tmp/human.out"
grep -Fq 'runtime-static opt/partition=0ms llc=0ms native sources=0ms link=0ms finalise=0ms' "$tmp/human.out"

cat >"$tmp/mismatched.trace" <<'TRACE'
MEH_PHASE BEGIN 0ms /src/main.meh analyse
MEH_PHASE BEGIN 1ms /src/main.meh module-load
MEH_PHASE END 4ms 4ms ok /src/main.meh analyse
TRACE
if awk -f "$helper" "$tmp/mismatched.trace" >"$tmp/mismatched.out" 2>"$tmp/mismatched.err"; then
	echo 'phase-summary accepted mismatched nesting' >&2
	exit 1
fi
[ ! -s "$tmp/mismatched.out" ]
grep -Fq 'invalid trace' "$tmp/mismatched.err"

cat >"$tmp/unclosed.trace" <<'TRACE'
MEH_PHASE BEGIN 0ms /src/main.meh analyse
TRACE
if awk -f "$helper" "$tmp/unclosed.trace" >"$tmp/unclosed.out" 2>"$tmp/unclosed.err"; then
	echo 'phase-summary accepted an unclosed phase' >&2
	exit 1
fi
[ ! -s "$tmp/unclosed.out" ]
grep -Fq 'open=1' "$tmp/unclosed.err"

cat >"$tmp/malformed.trace" <<'TRACE'
MEH_PHASE BEGIN broken /src/main.meh analyse
TRACE
if awk -f "$helper" "$tmp/malformed.trace" >"$tmp/malformed.out" 2>"$tmp/malformed.err"; then
	echo 'phase-summary accepted a malformed record' >&2
	exit 1
fi
[ ! -s "$tmp/malformed.out" ]
grep -Fq 'invalid trace' "$tmp/malformed.err"

cat >"$tmp/backwards.trace" <<'TRACE'
MEH_PHASE BEGIN 0ms /src/main.meh analyse
MEH_PHASE BEGIN 10ms /src/main.meh module-load
MEH_PHASE END 20ms 10ms ok /src/main.meh module-load
MEH_PHASE END 15ms 15ms ok /src/main.meh analyse
TRACE
if awk -f "$helper" "$tmp/backwards.trace" >"$tmp/backwards.out" 2>"$tmp/backwards.err"; then
	echo 'phase-summary accepted backwards timestamps' >&2
	exit 1
fi
[ ! -s "$tmp/backwards.out" ]
grep -Fq 'invalid trace' "$tmp/backwards.err"

echo 'selfhost phase summary: nested exclusive totals, target/runtime split, paired errors and malformed traces pass'
