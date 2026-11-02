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
[[ -n "$TIMEOUT" ]] || { printf 'error: wide scalar tuple map checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-map-scalar-wide-tuple.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed wide scalar tuple map checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'six- and seven-word scalar tuple maps ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_MAP_WIDE_TUPLE_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_MAP_WIDE_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/map_scalar_wide_tuple_values.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2
			exit 1
		fi
		set +e
		if [[ "$sanitizer" == address ]]; then
			ASAN_OPTIONS=halt_on_error=1:abort_on_error=1 MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" \
				> "$output.stdout" 2> "$output.stderr"
		else
			MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		fi
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s wide scalar tuple map (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	if [[ "${MEH_MAP_WIDE_TUPLE_BACKENDS:-darwin-arm64 llvm}" == 'darwin-arm64 llvm' ]]; then
		for suffix in stdout stderr; do cmp "$WORK/darwin-arm64-$sanitizer.$suffix" "$WORK/llvm-$sanitizer.$suffix"; done
	fi
	printf 'wide scalar tuple map reads, writes, comma-ok lookup and iteration: %s passed on %s with exact output and zero leaks\n' "$sanitizer" "${MEH_MAP_WIDE_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

cat > "$WORK/eight-word.meh" <<'EOF'
fn makeMap[T](value:T) map[string]T { ret map[string]T{"key":value} }
fn lookup[T](values:map[string]T) {
	value, found = values["key"]
	if !found { exit(1) }
	a,b,c,d,e,f,g,h = value
	if a != 1 or b != 2 or c != 3 or d != 4 or e != 5 or f != 6 or g != 7 or h != 8 { exit(2) }
}
fn main() { values = makeMap((int64(1),int64(2),int64(3),int64(4),int64(5),int64(6),int64(7),int64(8))); lookup(values) }
EOF
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/eight-word.expected.stderr"
for backend in ${MEH_MAP_WIDE_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
	output="$WORK/eight-word-$backend"
	if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/eight-word-$backend-cache" \
		"$TIMEOUT" -k 5 120 "$MEHC" build "$WORK/eight-word.meh" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force \
		--runtime full --static-runtime --static-stdlib -o "$output" > "$output.build.log" 2>&1; then
		cat "$output.build.log" >&2
		exit 1
	fi
	set +e
	MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
	rc=$?
	set -e
	if [[ "$rc" != 0 || -s "$output.stdout" ]] || ! cmp -s "$WORK/eight-word.expected.stderr" "$output.stderr"; then
		printf 'error: %s eight-word tuple map lookup returned %s or emitted unexpected output\n' "$backend" "$rc" >&2
		cat "$output.stdout" "$output.stderr" >&2
		exit 1
	fi
done
printf 'eight-word scalar tuple map lookup passed on %s\n' "${MEH_MAP_WIDE_TUPLE_BACKENDS:-darwin-arm64 llvm}"
