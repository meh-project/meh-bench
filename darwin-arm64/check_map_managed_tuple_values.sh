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
[[ -n "$TIMEOUT" ]] || { printf 'error: managed tuple map checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-map-managed-tuple-values.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed managed tuple map checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'map managed tuple values ok: 4, five-word map tuple ok\n' > "$WORK/expected.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_MAP_MANAGED_TUPLE_SANITIZERS:-none address}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_MAP_MANAGED_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/map_managed_tuple_values.meh" "${flags[@]}" -o "$output" \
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
			printf 'error: %s managed tuple map (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2
			exit 1
		fi
	done
	if [[ "${MEH_MAP_MANAGED_TUPLE_BACKENDS:-darwin-arm64 llvm}" == 'darwin-arm64 llvm' ]]; then
		for suffix in stdout stderr; do cmp "$WORK/darwin-arm64-$sanitizer.$suffix" "$WORK/llvm-$sanitizer.$suffix"; done
	fi
	printf 'managed tuple map values: %s passed on %s with exact destruction count and zero leaks\n' "$sanitizer" "${MEH_MAP_MANAGED_TUPLE_BACKENDS:-darwin-arm64 llvm}"
done

cat > "$WORK/wide.meh" <<'EOF'
fn makeMap[T](value:T) map[string]T { ret map[string]T{"key":value} }
fn main() {
	values = makeMap((int64(1), int64(2), int64(3), int64(4), int64(5), int64(6), int64(7), int64(8)))
	value, found = values["key"]
	if !found { exit(1) }
	a,b,c,d,e,f,g,h = value
	if a != 1 or b != 2 or c != 3 or d != 4 or e != 5 or f != 6 or g != 7 or h != 8 { exit(2) }
}
EOF
cat > "$WORK/iteration.meh" <<'EOF'
fn makeMap[T](value:T) map[string]T { ret map[string]T{"key":value} }
fn main() {
	values = makeMap((int64(1), "x", int64(3)))
	count = 0
	for key, value = values {
		first, label, third = value
		if key != "key" or first != 1 or label != "x" or third != 3 { exit(1) }
		count += 1
	}
	if count != 1 { exit(2) }
}
EOF
cat > "$WORK/manual-write.meh" <<'EOF'
mut Destroyed:int64
class MapWriteProbe {
	value:int64
	fn init(value:int64) { self.value = value }
	fn deinit() { Destroyed += 1 }
}
@manual
fn writePair[T](values:map[string]T, value:T) { values["key"] = value }
@manual
fn writeBorrowedPair[T](values:map[string]T, value:borrow[T]) { values["key"] = value }
fn makeMap[T](value:T) map[string]T { ret map[string]T{"key":value} }
fn writeImplicitMapValue()
{
	values = makeMap((new MapWriteProbe(1), "old"))
	pair = (new MapWriteProbe(2), "new")
	writePair(values, pair)
	stored, found = values["key"]
	probe, label = stored
	if !found or probe.value != 2 or label != "new" or Destroyed != 1 { exit(1) }
	delete(values, "key")
	free(values)
	probe, label = pair
	if probe.value != 2 or label != "new" or Destroyed != 1 { exit(2) }
}
fn writeExplicitBorrowedMapValue()
{
	values = makeMap((new MapWriteProbe(3), "old"))
	pair = (new MapWriteProbe(4), "borrowed")
	writeBorrowedPair(values, pair)
	stored, found = values["key"]
	probe, label = stored
	if !found or probe.value != 4 or label != "borrowed" or Destroyed != 3 { exit(3) }
	delete(values, "key")
	free(values)
	probe, label = pair
	if probe.value != 4 or label != "borrowed" or Destroyed != 3 { exit(4) }
}
fn main()
{
	writeImplicitMapValue()
	if Destroyed != 2 { exit(5) }
	writeExplicitBorrowedMapValue()
	if Destroyed != 4 { exit(6) }
}
EOF
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/empty.expected.stderr"
for fixture in iteration manual-write wide; do
	for sanitizer in none address; do
		if [[ "$fixture" != manual-write && "$sanitizer" == address ]]; then continue; fi
		flags=(--runtime full --static-runtime --static-stdlib)
		if [[ "$sanitizer" == address ]]; then flags+=(--sanitize=address); fi
		for backend in ${MEH_MAP_MANAGED_TUPLE_BACKENDS:-darwin-arm64 llvm}; do
			output="$WORK/$fixture-$backend-$sanitizer"
			if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$fixture-$backend-$sanitizer-cache" \
				"$TIMEOUT" -k 5 120 "$MEHC" build "$WORK/$fixture.meh" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force "${flags[@]}" \
				-o "$output" > "$output.build.log" 2>&1; then
				cat "$output.build.log" >&2
				exit 1
			fi
			set +e
			if [[ "$sanitizer" == address ]]; then
				ASAN_OPTIONS=halt_on_error=1:abort_on_error=1 MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
			else
				MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
			fi
			rc=$?
			set -e
			if [[ "$rc" != 0 || -s "$output.stdout" ]] || ! cmp -s "$WORK/empty.expected.stderr" "$output.stderr"; then
				printf 'error: %s managed tuple map %s (%s) returned %s or emitted unexpected output\n' "$backend" "$fixture" "$sanitizer" "$rc" >&2
				cat "$output.stdout" "$output.stderr" >&2
				exit 1
			fi
		done
		printf 'managed tuple map %s (%s) passed on %s\n' "$fixture" "$sanitizer" "${MEH_MAP_MANAGED_TUPLE_BACKENDS:-darwin-arm64 llvm}"
	done
done
printf 'borrowed managed tuple map writes retain values safely on each backend\n'
