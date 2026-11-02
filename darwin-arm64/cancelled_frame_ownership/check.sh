#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc || true)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$MEHC" && -n "$TIMEOUT" ]] || { printf 'error: mehc and timeout are required\n' >&2; exit 1; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-cancelled-frame-ownership.XXXXXX")"
failed=0
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 && "$failed" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving cancelled frame ownership results: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'cancelled frame ownership ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"

for sanitizer in ${MEH_CANCELLED_FRAME_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_CANCELLED_FRAME_BACKENDS:-darwin-arm64 llvm}; do
		binary="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 180 "$MEHC" build "$DIR/main.meh" "${flags[@]}" -o "$binary" \
			> "$binary.build.log" 2>&1; then
			printf 'error: %s (%s) build failed or timed out\n' "$backend" "$sanitizer" >&2
			cat "$binary.build.log" >&2
			failed=1
			continue
		fi
		for procs in 1 2; do
			set +e
			MEHPROCS="$procs" MEH_LEAK=1 MEH_ARENA=1 MEH_ARENA_SIZE=16384 \
				"$TIMEOUT" -k 5 30 "$binary" > "$binary.$procs.stdout" 2> "$binary.$procs.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$binary.$procs.stdout" || \
				! cmp -s "$WORK/expected.stderr" "$binary.$procs.stderr"; then
				printf 'error: %s cancelled frame ownership (%s, %s workers) returned %s or emitted unexpected output\n' \
					"$backend" "$sanitizer" "$procs" "$rc" >&2
				cat "$binary.$procs.stdout" "$binary.$procs.stderr" >&2
				failed=1
			fi
		done
		if [[ "$failed" == 0 ]]; then
			printf 'cancelled frame ownership: %s %s passed with 1/2 workers and confirmed stack migration\n' "$backend" "$sanitizer"
		fi
	done
done

if [[ "$failed" != 0 ]]; then exit 1; fi
