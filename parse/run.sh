#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Parse-parity differential: parses every corpus file with both the C++
# compiler (`meh dump-ast`, a raw parse) and the syntax module's own front
# end (bench/parse/meh/dump.meh) and diffs the canonical dumps byte for byte.
# A file both sides reject counts as a pass; a file both accept must produce
# identical output. Exits non-zero on the first divergence, so the suite stays
# green only while the two front ends agree.
#
# Usage:
#   ./run.sh                  # full corpus: examples + stdlib + non-reject tests
#   CORPUS='examples/**/*.meh' ./run.sh   # override the file glob(s)
#   ./run.sh --smoke          # smaller corpus (used by ctest, POSIX sh)
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEH="${MEH:-mehc}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEH
bench_report_compiler "meh" "$MEH"

if [ "${1:-}" = "--smoke" ]; then
	SMOKE=1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

"$MEH" build "$DIR/meh/dump.meh" -o "$TMP/meh_dump" --force >/dev/null 2>&1 \
	|| { echo "error: building the Meh dump driver failed" >&2; exit 1; }

# Build the corpus list into a temp file, then read it line by line.
if [ -n "${CORPUS:-}" ]; then
	(cd "$ROOT" && eval "ls $CORPUS 2>/dev/null") | sort >"$TMP/corpus"
else
	find "$ROOT/examples" "$ROOT/stdlib" -name '*.meh' -type f | sort >"$TMP/corpus"
	if [ -z "${SMOKE:-}" ]; then
		find "$ROOT/tests" -name '*.meh' -type f ! -path '*/reject/*' | sort >>"$TMP/corpus"
	fi
fi

pass=0
fail=0
total=0
failures=""
while IFS= read -r file; do
	total=$((total + 1))
	"$MEH" dump-ast "$file" >"$TMP/cpp" 2>/dev/null; cpprc=$?
	"$TMP/meh_dump" "$file" >"$TMP/meh" 2>/dev/null; mehrc=$?
	if [ $cpprc -ne 0 ] || [ $mehrc -ne 0 ]; then
		if [ $cpprc -eq $mehrc ]; then
			pass=$((pass + 1))
			continue
		fi
		fail=$((fail + 1))
		failures="$failures
  $file (cpp exit $cpprc, meh exit $mehrc)"
		continue
	fi
	if cmp -s "$TMP/cpp" "$TMP/meh"; then
		pass=$((pass + 1))
	else
		fail=$((fail + 1))
		failures="$failures
  $file"
	fi
done <"$TMP/corpus"

echo "parse-parity: $pass agreed, $fail diverged ($total files)"
if [ $fail -gt 0 ]; then
	printf '%s\n' "$failures" | head -21
	exit 1
fi
