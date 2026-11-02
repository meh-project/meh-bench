#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc || true)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$MEHC" ]] || { printf 'error: mehc not found; set MEHC to the compiler executable\n' >&2; exit 1; }
[[ -n "$TIMEOUT" ]] || { printf 'error: borrowed record tuple callback checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-borrowed-record-tuple-callbacks.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed borrowed record tuple callback checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

for fixture in borrowed_record_tuple_callbacks struct_borrowed_tuple_results borrowed_reference_tuples; do
	source="$DIR/$fixture.meh"
	limit=120
	case "$fixture" in
		borrowed_record_tuple_callbacks) marker='borrowed record tuple callbacks'; limit=15 ;;
		struct_borrowed_tuple_results) marker='struct borrowed tuple results'; source="$MEH_COMPILER_ROOT/tests/lang/$fixture.meh" ;;
		borrowed_reference_tuples) marker='borrowed reference tuples' ;;
	esac
	printf '%s ok\n' "$marker" > "$WORK/expected.stdout"
	: > "$WORK/expected.stderr"
	if [[ "$fixture" == borrowed_record_tuple_callbacks ]]; then printf '%s stderr ok\n' "$marker" >> "$WORK/expected.stderr"; fi
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' >> "$WORK/expected.stderr"
	for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address undefined thread}; do
		flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
		if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
		backends="${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
		for backend in $backends; do
			output="$WORK/$fixture-$backend-$sanitizer"
			if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
				"$TIMEOUT" -k 5 120 "$MEHC" build "$source" "${flags[@]}" -o "$output" \
				> "$output.build.log" 2>&1; then
				cat "$output.build.log" >&2
				exit 1
			fi
			set +e
			MEH_LEAK=1 "$TIMEOUT" -k 5 "$limit" "$output" > "$output.stdout" 2> "$output.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
				! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
				printf 'error: %s %s (%s) returned %s or emitted unexpected output\n' "$backend" "$marker" "$sanitizer" "$rc" >&2
				cat "$output.stdout" "$output.stderr" >&2
				exit 1
			fi
		done
		if [[ "$backends" == 'darwin-arm64 llvm' ]]; then
			for suffix in stdout stderr; do cmp "$WORK/$fixture-darwin-arm64-$sanitizer.$suffix" "$WORK/$fixture-llvm-$sanitizer.$suffix"; done
		fi
		printf '%s: %s passed on %s with zero leaks\n' "$marker" "$sanitizer" "$backends"
	done
done
