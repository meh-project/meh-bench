#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$TIMEOUT" ]] || { printf 'error: manual borrowed tuple checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-manual-borrowed-tuple-results.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed manual borrowed tuple checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"

for fixture in manual_borrowed_tuple_results manual_borrowed_value_results manual_borrowed_tuple_result_caller; do
	backends='darwin-arm64 llvm'
	printf 'manual borrowed tuple results ok: 13\n' > "$WORK/expected.stdout"
	if [[ "$fixture" == manual_borrowed_value_results ]]; then
		backends='darwin-arm64 llvm'
		printf 'manual borrowed value results ok: 10\n' > "$WORK/expected.stdout"
	fi
	if [[ "$fixture" == manual_borrowed_tuple_result_caller ]]; then
		printf 'manual borrowed tuple result caller ok\n' > "$WORK/expected.stdout"
	fi
	for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address undefined thread}; do
		flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
		if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
		for backend in $backends; do
			output="$WORK/$fixture-$backend-$sanitizer"
			if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
				"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/$fixture.meh" "${flags[@]}" -o "$output" \
				> "$output.build.log" 2>&1; then
				cat "$output.build.log" >&2; exit 1
			fi
			set +e
			MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
				! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
				printf 'error: %s %s (%s) returned %s or emitted unexpected output\n' "$backend" "$fixture" "$sanitizer" "$rc" >&2
				cat "$output.stdout" "$output.stderr" >&2; exit 1
			fi
		done
		printf '%s: %s passed (%s), with zero leaks\n' "$fixture" "$sanitizer" "$backends"
	done
done
