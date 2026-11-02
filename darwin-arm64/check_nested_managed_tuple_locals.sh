#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$TIMEOUT" ]] || { printf 'error: nested tuple checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-nested-managed-tuple-locals.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed nested tuple local checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT
printf 'nested managed tuple locals ok: 10\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"

for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/nested_managed_tuple_locals.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s nested tuple locals (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2; exit 1
		fi
	done
	printf 'nested managed tuple locals: %s passed (%s), with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

printf 'managed-2:2:3\nmanaged-2:2:3\n' > "$WORK/call-expected.stdout"
for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/call-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/call-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/nested_managed_tuple_call.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/call-expected.stdout" "$output.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s managed nested tuple call (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2; exit 1
		fi
	done
	printf 'managed nested tuple call: %s passed (%s), with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

for fixture in nested_managed_tuple_capture nested_managed_tuple_capture_overwrite nested_managed_tuple_interface_capture nested_managed_tuple_match nested_managed_tuple_capture_unsupported; do
	output="$WORK/$fixture"
	case "$fixture" in
		nested_managed_tuple_capture) printf 'nested managed tuple capture ok: 2\n' > "$WORK/$fixture.expected.stdout" ;;
		nested_managed_tuple_capture_overwrite) printf 'nested managed tuple capture overwrite ok: 2\n' > "$WORK/$fixture.expected.stdout" ;;
		nested_managed_tuple_interface_capture) printf 'nested managed tuple interface capture ok: 1\n' > "$WORK/$fixture.expected.stdout" ;;
		nested_managed_tuple_match) printf 'nested managed tuple match ok: 2\n' > "$WORK/$fixture.expected.stdout" ;;
		nested_managed_tuple_capture_unsupported) : > "$WORK/$fixture.expected.stdout" ;;
	esac
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/$fixture.expected.stderr"
	for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address}; do
		flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
		if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
		for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
			binary="$output-$backend-$sanitizer"
			if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$fixture-$backend-$sanitizer-cache" \
				"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/$fixture.meh" "${flags[@]}" -o "$binary" \
				> "$binary.build.log" 2>&1; then
				cat "$binary.build.log" >&2; exit 1
			fi
			set +e
			MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$binary" > "$binary.stdout" 2> "$binary.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/$fixture.expected.stdout" "$binary.stdout" || \
				! cmp -s "$WORK/$fixture.expected.stderr" "$binary.stderr"; then
				printf 'error: %s %s (%s) returned %s or emitted unexpected output\n' "$backend" "$fixture" "$sanitizer" "$rc" >&2
				cat "$binary.stdout" "$binary.stderr" >&2; exit 1
			fi
		done
		printf '%s: %s passed (%s), with zero leaks\n' "$fixture" "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
	done
done

printf 'manual borrowed nested tuple parameter ok\n' > "$WORK/manual-parameter.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/manual-parameter.stderr"
for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/manual-parameter-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/manual-parameter-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/nested_managed_tuple_manual_borrowed_parameter.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/manual-parameter.stdout" "$output.stdout" || \
			! cmp -s "$WORK/manual-parameter.stderr" "$output.stderr"; then
			printf 'error: %s manual nested tuple parameter (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2; exit 1
		fi
	done
	printf 'manual nested tuple parameter: %s passed on %s with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

printf 'nested managed tuple manual transfer ok: 4\n' > "$WORK/manual-transfer.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/manual-transfer.stderr"
for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/manual-transfer-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/manual-transfer-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/nested_managed_tuple_manual_transfer.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/manual-transfer.stdout" "$output.stdout" || \
			! cmp -s "$WORK/manual-transfer.stderr" "$output.stderr"; then
			printf 'error: %s manual nested tuple transfer (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2; exit 1
		fi
	done
	printf 'manual nested tuple transfer: %s passed on %s with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

printf 'valid nested borrowed parameter is positive parity coverage; unresolved ownership probes are outside this gate\n'
