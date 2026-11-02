#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# The every-language-feature verification bench: builds bench/features/main.meh
# with both drivers (the C++ `meh` and the Meh-written `mehc`), runs both and
# requires identical output, and reports each binary's size. It doubles as the
# correctness gate for the language (the program asserts every feature it
# exercises and exits non-zero on any failure) and as the size comparison for
# a feature-rich program.
#
# Usage:
#   ./run.sh                  # default
#   MEHC=/path/to/mehc ./run.sh
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEH="${MEH:-mehc}"
MEHC="${MEHC:-mehc}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEH
bench_resolve_compiler MEHC
bench_report_compiler "meh" "$MEH"
bench_report_compiler "mehc" "$MEHC"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"

stat_bytes() {
	if stat -f %z "$1" >/dev/null 2>&1; then
		stat -f %z "$1"
	else
		stat -c %s "$1"
	fi
}

fail=0
"$MEH" build "$DIR/main.meh" -o "$TMP/features_meh" --force >/dev/null 2>&1 \
	|| { echo "error: meh build failed" >&2; fail=1; }
"$MEHC" build "$DIR/main.meh" -o "$TMP/features_mehc" --force >/dev/null 2>&1 \
	|| { echo "error: mehc build failed" >&2; fail=1; }
if [ "$fail" -eq 1 ]; then exit 1; fi

"$TMP/features_meh" > "$TMP/out_meh" 2>&1; code_meh=$?
"$TMP/features_mehc" > "$TMP/out_mehc" 2>&1; code_mehc=$?
if [ "$code_meh" -ne 0 ]; then echo "error: meh binary exited $code_meh" >&2; fail=1; fi
if [ "$code_mehc" -ne 0 ]; then echo "error: mehc binary exited $code_mehc" >&2; fail=1; fi
if ! cmp -s "$TMP/out_meh" "$TMP/out_mehc"; then
	echo "error: output differs between drivers:" >&2
	diff "$TMP/out_meh" "$TMP/out_mehc" | head -5 >&2
	fail=1
fi

size_meh="$(stat_bytes "$TMP/features_meh")"
size_mehc="$(stat_bytes "$TMP/features_mehc")"

echo "== every-language-feature verification =="
printf "output: %s" "$(cat "$TMP/out_meh")"
printf "meh  binary: %s bytes\n" "$size_meh"
printf "mehc binary: %s bytes\n" "$size_mehc"
if [ "$fail" -eq 0 ]; then echo "ok: both drivers build, run and agree"; fi
exit "$fail"
