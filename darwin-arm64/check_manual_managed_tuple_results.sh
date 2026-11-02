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
[[ -n "$TIMEOUT" ]] || { printf 'error: manual managed tuple checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-manual-managed-tuple-results.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed manual managed tuple checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'manual managed tuple results ok\n' > "$WORK/expected.stdout"
printf 'manual managed tuple results stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_TUPLE_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	backends="${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
	for backend in $backends; do
		output="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/manual_managed_tuple_results.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2
			exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s manual managed tuple results (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	printf 'manual managed tuple results: %s passed on %s with zero leaks\n' "$sanitizer" "$backends"
done

printf 'manual borrowed tuple parameter ok: 1\n' > "$WORK/borrowed-parameter.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/borrowed-parameter.stderr"
for sanitizer in none address; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/borrowed-parameter-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/borrowed-parameter-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/manual_borrowed_tuple_parameter.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/borrowed-parameter.stdout" "$output.stdout" || ! cmp -s "$WORK/borrowed-parameter.stderr" "$output.stderr"; then
			printf 'error: %s manual borrowed tuple parameter (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2; exit 1
		fi
	done
	printf 'manual borrowed tuple parameter: %s passed on %s with caller ownership intact\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

run_borrowed_positive() {
	local fixture="$1" expected="$2" expected_stderr="${3:-}" sanitizer output rc
	printf '%s\n' "$expected" > "$WORK/$fixture.expected.stdout"
	if [[ -n "$expected_stderr" ]]; then
		printf '%s\n' "$expected_stderr" > "$WORK/$fixture.expected.stderr"
	else
		: > "$WORK/$fixture.expected.stderr"
	fi
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' >> "$WORK/$fixture.expected.stderr"
	for sanitizer in none address; do
		flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
		if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
		for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
			output="$WORK/$fixture-$backend-$sanitizer"
			if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$fixture-$backend-$sanitizer-cache" \
				"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/$fixture.meh" "${flags[@]}" -o "$output" \
				> "$output.build.log" 2>&1; then
				cat "$output.build.log" >&2; exit 1
			fi
			set +e
			MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/$fixture.expected.stdout" "$output.stdout" || \
				! cmp -s "$WORK/$fixture.expected.stderr" "$output.stderr"; then
				printf 'error: %s (%s) returned %s or emitted unexpected output\n' "$fixture" "$backend/$sanitizer" "$rc" >&2
				cat "$output.stdout" "$output.stderr" >&2; exit 1
			fi
		done
		printf '%s: %s passed on %s with caller ownership intact\n' "$fixture" "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
	done
}
run_borrowed_positive manual_borrowed_tuple_default_parameter 'manual borrowed default tuple parameter ok'
run_borrowed_positive manual_borrowed_tuple_forwarding 'manual borrowed tuple forwarding ok'
run_borrowed_positive manual_borrowed_tuple_global_retention 'borrowed tuple global retained after return ok'
run_borrowed_positive manual_borrowed_tuple_lane_lifetimes 'manual borrowed tuple lane lifetimes ok'
run_borrowed_positive manual_borrowed_tuple_results 'manual borrowed tuple results ok: 13'
run_borrowed_positive interface_borrowed_pair_callback 'interface borrowed pair callback ok' 'interface borrowed pair callback stderr ok'

expect_borrowed_rejection() {
	local fixture="$1" message="$2" output log rc
	output="$WORK/$fixture"
	log="$WORK/$fixture.log"
	set +e
	"$TIMEOUT" -k 5 30 "$MEHC" check "$DIR/$fixture.meh" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" == 0 || "$rc" == 124 || "$rc" == 137 ]] || \
		! rg -F "$message" "$log" >/dev/null || ! rg -F "$DIR/$fixture.meh:" "$log" >/dev/null; then
		printf 'error: shared ownership analysis did not reject %s promptly with a source-labelled diagnostic\n' "$fixture" >&2
		cat "$log" >&2; exit 1
	fi
}
expect_borrowed_rejection manual_borrowed_tuple_transfer_unsupported "cannot transfer borrowed value 'pair'"
printf 'manual borrowed tuple take-to-borrow transfer remains a shared source-labelled rejection\n'

printf 'borrowed tuple result ok: 2\n' > "$WORK/borrowed-result.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/borrowed-pair.stderr"
for sanitizer in none address; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/borrowed-result-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/borrowed-result-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/borrowed_tuple_result.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2
			exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/borrowed-result.stdout" "$output.stdout" || \
			! cmp -s "$WORK/borrowed-pair.stderr" "$output.stderr"; then
			printf 'error: %s borrowed tuple result (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	printf 'borrowed tuple result: %s passed on %s with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

printf 'manual borrowed pair result ok: 2\n' > "$WORK/borrowed-pair.stdout"
for sanitizer in none address; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/borrowed-pair-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/borrowed-pair-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/manual_borrowed_pair_result.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2
			exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/borrowed-pair.stdout" "$output.stdout" || \
			! cmp -s "$WORK/borrowed-pair.stderr" "$output.stderr"; then
			printf 'error: %s manual borrowed pair result (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	printf 'manual borrowed pair result: %s passed on %s with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

printf 'borrowed tuple parameter ok: 1\n' > "$WORK/borrowed-parameter.stdout"
for sanitizer in none address; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/borrowed-parameter-$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/borrowed-parameter-$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/borrowed_tuple_parameter.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2
			exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/borrowed-parameter.stdout" "$output.stdout" || \
			! cmp -s "$WORK/borrowed-pair.stderr" "$output.stderr"; then
			printf 'error: %s borrowed tuple parameter (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	printf 'borrowed tuple parameter: %s passed on %s with zero leaks\n' "$sanitizer" "${MEH_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

printf 'manual borrowed parameters, forwarding and retained globals are positive parity checks\n'
