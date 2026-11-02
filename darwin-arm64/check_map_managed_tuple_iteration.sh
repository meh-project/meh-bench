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
[[ -n "$TIMEOUT" ]] || { printf 'error: managed tuple map iteration checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-map-managed-tuple-iteration.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed managed tuple map iteration checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'managed tuple map iteration ok: 2\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_MAP_ITERATION_SANITIZERS:-none address}; do
	for backend in ${MEH_MAP_ITERATION_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/$backend-$sanitizer"
		flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
		if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/map_managed_tuple_iteration.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2
			exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || ! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s managed tuple map iteration (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	if [[ "${MEH_MAP_ITERATION_BACKENDS:-darwin-arm64 llvm}" == 'darwin-arm64 llvm' ]]; then
		for suffix in stdout stderr; do cmp "$WORK/darwin-arm64-$sanitizer.$suffix" "$WORK/llvm-$sanitizer.$suffix"; done
	fi
	printf 'managed tuple map iteration: %s passed on %s with exact output and zero leaks\n' "$sanitizer" "${MEH_MAP_ITERATION_BACKENDS:-darwin-arm64 llvm}"
done
