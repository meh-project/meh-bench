#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc || true)}"
STDLIB="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
FIXTURE="$DIR/managed_tuple_ownership_builtins.meh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-managed-tuple-ownership.XXXXXX")"
cleanup() {
	local rc=$?
	if (( rc == 0 )); then
		rm -rf "$WORK"
	else
		printf 'preserving failed managed tuple ownership checks: %s (exit %s)\n' "$WORK" "$rc" >&2
	fi
}
trap cleanup EXIT

if [[ -z "$MEHC" ]]; then
	printf 'error: mehc not found; set MEHC to the compiler executable\n' >&2
	exit 1
fi
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$TIMEOUT" ]] || { printf 'error: managed tuple ownership checks require timeout or gtimeout\n' >&2; exit 1; }

printf 'managed tuple ownership builtins ok\n' > "$WORK/expected.stdout"
printf 'managed tuple ownership builtins stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in none address undefined thread; do
	flags=(--force --stdlib "$STDLIB" --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in darwin-arm64 llvm; do
		output="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH:-}" \
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 90 "$MEHC" build "$FIXTURE" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2
			exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 10 "$output" > "$output.stdout" 2> "$output.stderr"
		run_rc=$?
		set -e
		printf '%s\n' "$run_rc" > "$output.status"
		if [[ "$run_rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s managed tuple ownership (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$run_rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	printf 'managed tuple ownership: share, move and take pass %s on both backends\n' "$sanitizer"
done
