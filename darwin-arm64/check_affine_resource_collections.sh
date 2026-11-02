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
[[ -n "$TIMEOUT" ]] || { printf 'error: affine collection checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-affine-resource-collections.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed affine collection checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

fixtures=(lists maps channels)
for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for fixture in "${fixtures[@]}"; do
		case "$fixture" in
			lists) expected="affine resource lists ok" ;;
			maps) expected="affine resource maps ok" ;;
			channels) expected="affine resource channels ok" ;;
		esac
		printf '%s\n' "$expected" > "$WORK/expected.stdout"
		printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
		for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
			if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$fixture-$backend-$sanitizer-cache" \
				"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/affine_resource_$fixture.meh" "${flags[@]}" \
				-o "$WORK/$fixture-$backend-$sanitizer" > "$WORK/$fixture-$backend-$sanitizer.build.log" 2>&1; then
				cat "$WORK/$fixture-$backend-$sanitizer.build.log" >&2
				exit 1
			fi
			set +e
			MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$WORK/$fixture-$backend-$sanitizer" \
				> "$WORK/$fixture-$backend-$sanitizer.stdout" 2> "$WORK/$fixture-$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$WORK/$fixture-$backend-$sanitizer.stdout" || \
				! cmp -s "$WORK/expected.stderr" "$WORK/$fixture-$backend-$sanitizer.stderr"; then
				printf 'error: %s %s (%s) returned %s or emitted unexpected output\n' "$backend" "$fixture" "$sanitizer" "$rc" >&2
				cat "$WORK/$fixture-$backend-$sanitizer.stdout" "$WORK/$fixture-$backend-$sanitizer.stderr" >&2
				exit 1
			fi
		done
		printf 'affine resource %s: %s passed (%s), with zero leaks\n' "$fixture" "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
	done
done
