#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$TIMEOUT" ]] || { printf 'error: nested tuple checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-nested-scalar-tuples.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed nested tuple checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT
printf 'nested scalar tuples ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"

for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/nested_scalar_tuples.meh" "${flags[@]}" -o "$WORK/$backend-$sanitizer" \
			> "$WORK/$backend-$sanitizer.build.log" 2>&1; then
			cat "$WORK/$backend-$sanitizer.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$WORK/$backend-$sanitizer" > "$WORK/$backend-$sanitizer.stdout" 2> "$WORK/$backend-$sanitizer.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$WORK/$backend-$sanitizer.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$WORK/$backend-$sanitizer.stderr"; then
			printf 'error: %s nested tuples (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$WORK/$backend-$sanitizer.stdout" "$WORK/$backend-$sanitizer.stderr" >&2; exit 1
		fi
	done
	printf 'nested scalar tuples: %s passed (%s), with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

for backend in darwin-arm64 llvm; do
	for fixture in nested_tuple_shape_mismatch nested_tuple_arity_mismatch; do
		output="$WORK/$backend-$fixture"
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-rejection-cache" \
			"$TIMEOUT" -k 5 30 "$MEHC" build "$DIR/$fixture.meh" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$output" \
			> "$output.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" == 0 || "$rc" == 124 || "$rc" == 137 ]] || \
			! rg -q "$fixture.meh:4(:[0-9]+)?:.*cannot assign tuple" "$output.log"; then
			printf 'error: %s %s did not fail promptly with the expected source-labelled diagnostic\n' "$backend" "$fixture" >&2
			cat "$output.log" >&2
			exit 1
		fi
	done
done
printf 'nested tuple shape and arity rejections passed on both backends\n'
