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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-channel-cancellation.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed channel cancellation checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'channel cancellation ownership ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_CHANNEL_CANCELLATION_SANITIZERS:-none address thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_CHANNEL_CANCELLATION_BACKENDS:-darwin-arm64 llvm}; do
		binary="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 180 "$MEHC" build "$DIR/channel_cancellation_ownership/main.meh" "${flags[@]}" -o "$binary" \
			> "$binary.build.log" 2>&1; then
			cat "$binary.build.log" >&2; exit 1
		fi
		baseline=""
		for repeat in 32 128; do
			set +e
			MEHPROCS=1 MEH_LEAK=1 MEH_MEMORY_STATS=1 MEH_CHANNEL_CANCELLATION_REPEAT="$repeat" \
				"$TIMEOUT" -k 5 30 "$binary" > "$binary.$repeat.stdout" 2> "$binary.$repeat.stderr"
			rc=$?
			set -e
			sed '/^meh memory stats: /d' "$binary.$repeat.stderr" > "$binary.filtered.stderr"
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$binary.$repeat.stdout" || \
				! cmp -s "$WORK/expected.stderr" "$binary.filtered.stderr" || \
				! rg -q '^meh memory stats: raw_allocs=[0-9]+ raw_frees=[0-9]+ ' "$binary.$repeat.stderr"; then
				printf 'error: %s channel cancellation (%s, %s rounds) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$repeat" "$rc" >&2
				cat "$binary.$repeat.stdout" "$binary.$repeat.stderr" >&2; exit 1
			fi
			allocs="$(sed -n 's/.*raw_allocs=\([0-9][0-9]*\).*/\1/p' "$binary.$repeat.stderr")"
			frees="$(sed -n 's/.*raw_frees=\([0-9][0-9]*\).*/\1/p' "$binary.$repeat.stderr")"
			net=$((allocs - frees))
			if [[ "$repeat" == 32 ]]; then baseline="$net"
			elif (( net > baseline )); then
				printf 'error: %s %s cancellation allocations grow from %s to %s\n' "$backend" "$sanitizer" "$baseline" "$net" >&2; exit 1
			fi
		done
		printf 'channel cancellation: %s %s passed exact destruction and non-growing allocations at 32/128 rounds\n' "$backend" "$sanitizer"
	done
done
