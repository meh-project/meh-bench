#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc || true)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$MEHC" && -n "$TIMEOUT" ]] || { printf 'error: mehc and timeout are required\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-channel-cleanup.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed channel cleanup checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'channel cancellation cleanup ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_CHANNEL_CLEANUP_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_CHANNEL_CLEANUP_BACKENDS:-darwin-arm64 llvm}; do
		binary="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 180 "$MEHC" build "$DIR/channel_cancellation_cleanup/main.meh" "${flags[@]}" -o "$binary" \
			> "$binary.build.log" 2>&1; then
			cat "$binary.build.log" >&2; exit 1
		fi
		for procs in 1 2; do
			set +e
			MEHPROCS="$procs" MEH_LEAK=1 "$TIMEOUT" -k 5 30 "$binary" \
				> "$binary.$procs.stdout" 2> "$binary.$procs.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$binary.$procs.stdout" || \
				! cmp -s "$WORK/expected.stderr" "$binary.$procs.stderr"; then
				printf 'error: %s cleanup (%s, %s workers) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$procs" "$rc" >&2
				cat "$binary.$procs.stdout" "$binary.$procs.stderr" >&2; exit 1
			fi
		done
		printf 'channel cleanup: %s %s passed re-entrant and parked destructors with 1/2 workers\n' "$backend" "$sanitizer"
	done
done
