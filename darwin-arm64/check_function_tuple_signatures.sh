#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$TIMEOUT" ]] || { printf 'error: function tuple checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-function-tuple-signatures.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed function tuple checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT
printf 'function tuple signatures ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"

# Both backends must accept the same callback signature before lowering.
for backend in darwin-arm64 llvm; do
	MEH_BACKEND="${backend#darwin-arm64}" "$TIMEOUT" -k 5 30 "$MEHC" check "$DIR/function_tuple_signatures.meh" \
		--stdlib "$MEH_COMPILER_ROOT/stdlib" > "$WORK/$backend.check.log" 2>&1 || {
		cat "$WORK/$backend.check.log" >&2; exit 1;
	}
done

for sanitizer in ${MEH_FUNCTION_TUPLE_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_FUNCTION_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/function_tuple_signatures.meh" "${flags[@]}" -o "$WORK/$backend-$sanitizer" \
			> "$WORK/$backend-$sanitizer.build.log" 2>&1; then
			cat "$WORK/$backend-$sanitizer.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$WORK/$backend-$sanitizer" > "$WORK/$backend-$sanitizer.stdout" 2> "$WORK/$backend-$sanitizer.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$WORK/$backend-$sanitizer.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$WORK/$backend-$sanitizer.stderr"; then
			printf 'error: %s function tuples (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$WORK/$backend-$sanitizer.stdout" "$WORK/$backend-$sanitizer.stderr" >&2; exit 1
		fi
	done
	printf 'function tuple signatures: %s passed (%s), with zero leaks\n' "$sanitizer" "${MEH_FUNCTION_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done
printf 'function tuple signatures passed on both backends\n'
