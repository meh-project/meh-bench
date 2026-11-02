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
[[ -n "$TIMEOUT" ]] || { printf 'error: managed pair channel checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-managed-pair-channels.XXXXXX")"
BACKENDS="${MEH_MANAGED_PAIR_CHANNEL_BACKENDS:-darwin-arm64 llvm}"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed managed pair channel checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'managed pair channels ok: 6\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_MANAGED_PAIR_CHANNEL_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in $BACKENDS; do
		binary="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/managed_pair_channels.meh" "${flags[@]}" -o "$binary" \
			> "$binary.build.log" 2>&1; then
			cat "$binary.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 20 "$binary" > "$binary.stdout" 2> "$binary.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$binary.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$binary.stderr"; then
			printf 'error: %s managed pair channel fixture (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$binary.stdout" "$binary.stderr" >&2; exit 1
		fi
	done
	printf 'managed pair channels: %s passed on %s with zero leaks\n' "$sanitizer" "$BACKENDS"
done

printf 'managed pair channel select and range ok: 8\n' > "$WORK/managed-select-range.stdout"
for sanitizer in none address; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_MANAGED_PAIR_CHANNEL_BACKENDS:-darwin-arm64 llvm}; do
		binary="$WORK/managed-select-range-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/managed-select-range-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/managed_pair_channel_select_range.meh" "${flags[@]}" -o "$binary" \
			> "$binary.build.log" 2>&1; then
			cat "$binary.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 20 "$binary" > "$binary.stdout" 2> "$binary.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/managed-select-range.stdout" "$binary.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$binary.stderr"; then
			printf 'error: %s managed pair select/range fixture (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$binary.stdout" "$binary.stderr" >&2; exit 1
		fi
	done
	printf 'managed pair select/range: %s passed on %s with eight exact destructions and zero leaks\n' "$sanitizer" "${MEH_MANAGED_PAIR_CHANNEL_BACKENDS:-darwin-arm64 llvm}"
done

printf 'managed wide channel select and range ok: 29\n' > "$WORK/managed-wide.stdout"
for sanitizer in ${MEH_MANAGED_WIDE_CHANNEL_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_MANAGED_PAIR_CHANNEL_BACKENDS:-darwin-arm64 llvm}; do
		binary="$WORK/managed-wide-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/managed-wide-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/managed_wide_channel_select_range.meh" "${flags[@]}" -o "$binary" \
			> "$binary.build.log" 2>&1; then
			cat "$binary.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 20 "$binary" > "$binary.stdout" 2> "$binary.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/managed-wide.stdout" "$binary.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$binary.stderr"; then
			printf 'error: %s managed wide channel fixture (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$binary.stdout" "$binary.stderr" >&2; exit 1
		fi
	done
	printf 'managed wide channels: %s passed on %s with 29 exact destructions and zero leaks\n' "$sanitizer" "${MEH_MANAGED_PAIR_CHANNEL_BACKENDS:-darwin-arm64 llvm}"
done

for element in managed scalar; do
	for kind in select range; do
		if [[ "$element" == managed ]]; then
			fixture="$DIR/managed_pair_channel_${kind}_unsupported.meh"
			printf 'managed eight-word channel %s probe ok\n' "$kind" > "$WORK/$element-$kind.expected.stdout"
		else
			fixture="$DIR/scalar_wide_channel_${kind}_unsupported.meh"
			printf 'scalar eight-word channel %s probe ok\n' "$kind" > "$WORK/$element-$kind.expected.stdout"
		fi
		printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/$element-$kind.expected.stderr"
		for sanitizer in none address; do
			flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
			if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
			for backend in ${MEH_MANAGED_PAIR_CHANNEL_BACKENDS:-darwin-arm64 llvm}; do
				binary="$WORK/$element-$kind-$backend-$sanitizer"
				if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$element-$kind-$backend-$sanitizer-cache" \
					"$TIMEOUT" -k 5 120 "$MEHC" build "$fixture" "${flags[@]}" -o "$binary" \
					> "$binary.build.log" 2>&1; then
					cat "$binary.build.log" >&2; exit 1
				fi
				set +e
				MEH_LEAK=1 "$TIMEOUT" -k 5 20 "$binary" > "$binary.stdout" 2> "$binary.stderr"
				rc=$?
				set -e
				if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/$element-$kind.expected.stdout" "$binary.stdout" || \
					! cmp -s "$WORK/$element-$kind.expected.stderr" "$binary.stderr"; then
					printf 'error: %s eight-word channel %s %s (%s) returned %s or emitted unexpected output\n' "$backend" "$element" "$kind" "$sanitizer" "$rc" >&2
					cat "$binary.stdout" "$binary.stderr" >&2; exit 1
				fi
			done
		done
		printf '%s eight-word channel %s passed in normal and ASan modes on %s\n' "$element" "$kind" "${MEH_MANAGED_PAIR_CHANNEL_BACKENDS:-darwin-arm64 llvm}"
	done
done
printf 'eight-word scalar and managed channel select/range are positive backend parity checks\n'
