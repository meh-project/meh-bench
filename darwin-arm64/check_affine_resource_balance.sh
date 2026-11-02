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
[[ -n "$TIMEOUT" ]] || { printf 'error: affine resource balance checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-affine-resource-balance.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed affine resource balance checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND=llvm MEH_CACHE_DIR="$WORK/build-cache" \
	"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/affine_resource_balance.meh" \
	--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib \
	-o "$WORK/affine-resource-balance" > "$WORK/build.log" 2>&1; then
	cat "$WORK/build.log" >&2
	exit 1
fi

for kind in maps channels; do
	net32=""
	net128=""
	for repeat in 32 128; do
		set +e
		MEH_MEMORY_STATS=1 MEH_AFFINE_KIND="$kind" MEH_AFFINE_REPEAT="$repeat" \
			"$TIMEOUT" -k 5 30 "$WORK/affine-resource-balance" \
			> "$WORK/$kind-$repeat.stdout" 2> "$WORK/$kind-$repeat.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]]; then
			printf 'error: %s resource balance fixture (%s iterations) returned %s\n' "$kind" "$repeat" "$rc" >&2
			cat "$WORK/$kind-$repeat.stdout" "$WORK/$kind-$repeat.stderr" >&2
			exit 1
		fi
		printf 'affine resource %s balance check: %s iterations\n' "$kind" "$repeat" > "$WORK/expected.stdout"
		if ! cmp -s "$WORK/expected.stdout" "$WORK/$kind-$repeat.stdout"; then
			cat "$WORK/$kind-$repeat.stdout" >&2
			printf 'error: %s resource balance fixture emitted unexpected output\n' "$kind" >&2
			exit 1
		fi
		allocs="$(sed -n 's/.*raw_allocs=\([0-9][0-9]*\).*/\1/p' "$WORK/$kind-$repeat.stderr")"
		frees="$(sed -n 's/.*raw_frees=\([0-9][0-9]*\).*/\1/p' "$WORK/$kind-$repeat.stderr")"
		if [[ -z "$allocs" || -z "$frees" ]]; then
			cat "$WORK/$kind-$repeat.stderr" >&2
			printf 'error: memory statistics were missing for %s (%s iterations)\n' "$kind" "$repeat" >&2
			exit 1
		fi
		net=$((allocs - frees))
		if [[ "$repeat" == 32 ]]; then net32="$net"; else net128="$net"; fi
		printf '%s: iterations=%s raw_allocs=%s raw_frees=%s net=%s\n' "$kind" "$repeat" "$allocs" "$frees" "$net"
	done
	if [[ "$net32" != "$net128" ]]; then
		printf 'error: %s raw allocation balance grows from %s at 32 to %s at 128 iterations\n' "$kind" "$net32" "$net128" >&2
		exit 1
	fi
	done
printf 'affine resource map/channel allocations balance across 32 and 128 iterations\n'
