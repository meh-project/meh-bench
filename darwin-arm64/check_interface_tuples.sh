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
[[ -n "$TIMEOUT" ]] || { printf 'error: interface tuple checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-interface-tuples.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed interface tuple checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'interface tuple ownership ok: 7\n' > "$WORK/expected.stdout"
printf 'interface tuple ownership stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	output="$WORK/llvm-$sanitizer"
	if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND=llvm MEH_CACHE_DIR="$WORK/$sanitizer-cache" \
		"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/interface_tuple_lifetimes.meh" "${flags[@]}" -o "$output" \
		> "$output.build.log" 2>&1; then
		cat "$output.build.log" >&2; exit 1
	fi
	set +e
	MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
	rc=$?
	set -e
	if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
		! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
		printf 'error: LLVM interface tuples (%s) returned %s or emitted unexpected output\n' "$sanitizer" "$rc" >&2
		cat "$output.stdout" "$output.stderr" >&2; exit 1
	fi
	printf 'LLVM interface tuples: %s passed, with seven destructors and zero leaks\n' "$sanitizer"
done

sh "$MEH_COMPILER_ROOT/tests/toolchain/darwin_arm64_interface_tuple_generic_call_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
sh "$MEH_COMPILER_ROOT/tests/toolchain/darwin_arm64_interface_tuple_coroutines_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
