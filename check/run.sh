#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Check-parity differential: type-checks every corpus file with both the C++
# compiler (`meh check`) and the Meh-written front end (mehc/), and compares
# accept/reject. A divergence not listed in known.tsv fails the run; the list
# shrinks as mehc implements more of the language. The ctest smoke test runs
# with --smoke, which only requires the curated always-agree list.
#
# Usage:
#   ./run.sh              # full corpus: examples + stdlib + tests
#   ./run.sh --smoke      # examples + reject only, still with the allowlist
set -uo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEH="${MEH:-mehc}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEH
bench_report_compiler "meh" "$MEH"
export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"
KNOWN="$DIR/known.tsv"

if [ "${1:-}" = "--smoke" ]; then
	SMOKE=1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

"$MEH" build "$ROOT/mehc/" -o "$TMP/mehc" --force >/dev/null 2>&1 \
	|| { echo "error: building mehc failed" >&2; exit 1; }

# Known divergences: one file path per line (blank lines and # comments
# ignored). Lines matching a diverging file are allowed.
known=""
if [ -f "$KNOWN" ]; then
	known="$(grep -v '^\s*#' "$KNOWN" 2>/dev/null | grep -v '^\s*$')"
fi

corpus="$TMP/corpus"
find "$ROOT/examples" "$ROOT/stdlib" -name '*.meh' -type f | sort >"$corpus"
if [ -z "${SMOKE:-}" ]; then
	find "$ROOT/tests" -name '*.meh' -type f ! -path '*/reject/*' | sort >>"$corpus"
fi
find "$ROOT/tests/reject" -name '*.meh' -type f | sort >>"$corpus"

agree=0
disagree=0
allowed=0
total=0
failures=""
while IFS= read -r file; do
	total=$((total + 1))
	"$MEH" check "$file" >/dev/null 2>&1; cpprc=$?
	"$TMP/mehc" check --stdlib "$ROOT/stdlib" "$file" >/dev/null 2>&1; mehrc=$?
	[ $cpprc -eq 0 ] && cpp=pass || cpp=reject
	[ $mehrc -eq 0 ] && meh=pass || meh=reject
	if [ "$cpp" = "$meh" ]; then
		agree=$((agree + 1))
	else
		if [ -n "$known" ] && printf '%s\n' "$known" | grep -qx "$file"; then
			allowed=$((allowed + 1))
		else
			disagree=$((disagree + 1))
			failures="$failures
  $file (cpp $cpp, meh $meh)"
		fi
	fi
done <"$corpus"

echo "check-parity: $agree agreed, $allowed allowed divergences, $disagree unexpected ($total files)"
if [ $disagree -gt 0 ]; then
	printf '%s\n' "$failures" | head -30
	exit 1
fi
