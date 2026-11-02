#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Tracks the size of a hello-world binary: the base overhead every Meh program
# carries (runtime + program code + the reproducible code signature). Building
# and running hello verifies the overhead stays functional, not just small.
#
# Usage:
#   ./run.sh                  # measure, print, record size changes
#   ./run.sh --smoke          # measure and print only (used by ctest)
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-mehc}"
HISTORY="$DIR/sizes.tsv"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
bench_report_compiler "meh" "$MEHC"

if [ "${1:-}" = "--smoke" ]; then
	SMOKE=1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
CACHE="$TMP/cache"
export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"
export MEH_CACHE_DIR="$CACHE"

stat_bytes() {
	if stat -f %z "$1" >/dev/null 2>&1; then
		stat -f %z "$1"
	else
		stat -c %s "$1"
	fi
}

"$MEHC" build "$ROOT/examples/basics/hello.meh" -o "$TMP/hello" --force \
	> /dev/null 2>&1 || { echo "error: building hello failed" >&2; exit 1; }
size="$(stat_bytes "$TMP/hello")"
"$TMP/hello" > "$TMP/out" 2>&1 || { echo "error: hello binary did not run" >&2; exit 1; }
# The literal-format fast path must keep the format engine out of a program
# that only prints literals; a regression would both bloat hello and re-link
# the renderer.
"$MEHC" emit-ir "$ROOT/examples/basics/hello.meh" -o "$TMP/hello.ll" --force \
	> /dev/null 2>&1 || { echo "error: emitting hello IR failed" >&2; exit 1; }
if grep -qE 'call .*@meh_fmt\b' "$TMP/hello.ll"; then
	echo "error: hello links the format engine; the literal-format fast path regressed" >&2
	exit 1
fi

commit="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"

echo "== base binary overhead (hello) =="
printf "hello binary: %s bytes\n" "$size"
printf "output: %s" "$(cat "$TMP/out")"

if [ "${SMOKE:-0}" -eq 0 ]; then
	last="$(grep -v '^commit' "$HISTORY" 2>/dev/null | tail -n 1 | awk '{print $2}')"
	[ -f "$HISTORY" ] || { echo "commit bytes" > "$HISTORY"; last=""; }
	if [ -n "$last" ] && [ "$last" != "$size" ]; then
		delta=$((size - last))
		printf "size change: %+d bytes (was %s)\n" "$delta" "$last"
	fi
	if [ -z "$last" ] || [ "$last" != "$size" ]; then
		printf "%s %s\n" "$commit" "$size" >> "$HISTORY"
	fi
fi
echo
