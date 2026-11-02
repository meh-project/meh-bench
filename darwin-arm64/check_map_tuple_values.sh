#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$TIMEOUT" ]] || { printf 'error: map tuple checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-map-tuple-values.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed map tuple checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT
printf 'map tuple values ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"

for sanitizer in ${MEH_MAP_TUPLE_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_MAP_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/map_tuple_values.meh" "${flags[@]}" -o "$WORK/$backend-$sanitizer" \
			> "$WORK/$backend-$sanitizer.build.log" 2>&1; then
			cat "$WORK/$backend-$sanitizer.build.log" >&2; exit 1
		fi
		set +e
		if [[ "$sanitizer" == address ]]; then
			ASAN_OPTIONS=halt_on_error=1:abort_on_error=1 MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$WORK/$backend-$sanitizer" \
				> "$WORK/$backend-$sanitizer.stdout" 2> "$WORK/$backend-$sanitizer.stderr"
		else
			MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$WORK/$backend-$sanitizer" \
				> "$WORK/$backend-$sanitizer.stdout" 2> "$WORK/$backend-$sanitizer.stderr"
		fi
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$WORK/$backend-$sanitizer.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$WORK/$backend-$sanitizer.stderr"; then
			printf 'error: %s map tuple values (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$WORK/$backend-$sanitizer.stdout" "$WORK/$backend-$sanitizer.stderr" >&2; exit 1
		fi
	done
	if [[ "${MEH_MAP_TUPLE_BACKENDS:-darwin-arm64 llvm}" == 'darwin-arm64 llvm' ]]; then
		for suffix in stdout stderr; do cmp "$WORK/darwin-arm64-$sanitizer.$suffix" "$WORK/llvm-$sanitizer.$suffix"; done
	fi
	printf 'map tuple values: %s passed (%s), with zero leaks\n' "$sanitizer" "${MEH_MAP_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done
