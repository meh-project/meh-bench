#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc || true)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -n "$MEHC" && -n "$TIMEOUT" ]] || { printf 'error: union initialiser checks require mehc and timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-union-initialisers.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed union initialiser checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT
printf 'scalar union initialisers ok\n' > "$WORK/expected.stdout"
printf 'scalar union initialisers stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_UNION_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	for backend in ${MEH_UNION_BACKENDS:-darwin-arm64 llvm}; do
		output="$WORK/$backend-$sanitizer"
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$output-cache" "$TIMEOUT" -k 5 120 \
			"$MEHC" build "$DIR/scalar_union_initialisers.meh" "${flags[@]}" -o "$output" > "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || ! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s union initialisers (%s) returned %s or unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2; exit 1
		fi
	done
	printf 'scalar union initialisers: %s passed with zero leaks\n' "$sanitizer"
done
cat > "$WORK/unknown-field.meh" <<'EOF'
union LiteralOverlay { bits:uint64 }
fn main()
{
	value = new LiteralOverlay{missing:uint64(42)}
	_ = value
}
EOF
for backend in darwin-arm64 llvm; do
	set +e
	MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/rejection-cache" "$TIMEOUT" -k 5 30 "$MEHC" build "$WORK/unknown-field.meh" \
		--runtime full --static-runtime --static-stdlib --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$WORK/rejected" > "$WORK/rejection.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" == 0 || "$rc" == 124 || "$rc" == 137 ]] || ! grep -Fq "$WORK/unknown-field.meh:4:" "$WORK/rejection.log" || \
		! grep -Fq "has no field 'missing'" "$WORK/rejection.log"; then
		cat "$WORK/rejection.log" >&2; exit 1
	fi
done
printf 'scalar union initialisers: invalid fields rejected promptly with source locations\n'
cat > "$WORK/aggregate-field.meh" <<'EOF'
struct LiteralRecord { bits:uint64; flag:bool }
union LiteralOverlay { record:LiteralRecord; bits:uint64 }
fn main()
{
	value = new LiteralOverlay{record:new LiteralRecord}
	_ = value
}
EOF
for backend in darwin-arm64 llvm; do
	set +e
	MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/aggregate-rejection-cache" "$TIMEOUT" -k 5 30 "$MEHC" build "$WORK/aggregate-field.meh" \
		--runtime full --static-runtime --static-stdlib --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$WORK/aggregate-rejected" > "$WORK/aggregate-rejection.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" == 0 || "$rc" == 124 || "$rc" == 137 ]] || ! grep -Fq "$WORK/aggregate-field.meh:2:1: error:" "$WORK/aggregate-rejection.log"; then
		cat "$WORK/aggregate-rejection.log" >&2; exit 1
	fi
	if ! grep -Fq "union field 'record' requires a flat record of 64-bit numeric fields" "$WORK/aggregate-rejection.log"; then
		cat "$WORK/aggregate-rejection.log" >&2; exit 1
	fi
done
printf 'scalar union initialisers: unsupported aggregate fields rejected with source locations\n'
