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
[[ -n "$TIMEOUT" ]] || { printf 'error: scalar union checks require timeout or gtimeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-scalar-unions.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed scalar union checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'scalar unions ok\n' > "$WORK/expected.stdout"
printf 'scalar unions stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_UNION_SANITIZERS:-none address undefined thread}; do
	flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --force --runtime full --static-runtime --static-stdlib)
	if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
	backends="${MEH_UNION_BACKENDS:-darwin-arm64 llvm}"
	for backend in $backends; do
		output="$WORK/$backend-$sanitizer"
		if ! /usr/bin/env -u MEH_LEAK MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/$backend-$sanitizer-cache" \
			"$TIMEOUT" -k 5 120 "$MEHC" build "$DIR/scalar_unions.meh" "${flags[@]}" -o "$output" \
			> "$output.build.log" 2>&1; then
			cat "$output.build.log" >&2; exit 1
		fi
		set +e
		MEH_LEAK=1 "$TIMEOUT" -k 5 15 "$output" > "$output.stdout" 2> "$output.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$output.status"
		if [[ "$rc" != 0 ]] || ! cmp -s "$WORK/expected.stdout" "$output.stdout" || \
			! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
			printf 'error: %s scalar unions (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
			cat "$output.stdout" "$output.stderr" >&2; exit 1
		fi
		if [[ "$sanitizer" == none ]]; then
			# Raw union storage has no class leak-registry entry. Repeating the
			# same work must not increase allocations left alive at shutdown.
			for repeat in 1 2; do
				if ! MEH_UNION_REPEAT="$repeat" MEH_LEAK=1 MEH_MEMORY_STATS=1 \
					"$TIMEOUT" -k 5 15 "$output" > "$output.$repeat.stdout" 2> "$output.$repeat.stderr"; then
					cat "$output.$repeat.stdout" "$output.$repeat.stderr" >&2; exit 1
				fi
				sed '/^meh memory stats: /d' "$output.$repeat.stderr" > "$output.$repeat.filtered"
				cmp "$WORK/expected.stdout" "$output.$repeat.stdout"
				cmp "$WORK/expected.stderr" "$output.$repeat.filtered"
				awk '/^meh memory stats:/ {
					for (i=1; i<=NF; i++) {
						if ($i ~ /^raw_allocs=/) { split($i, a, "="); allocs=a[2] }
						if ($i ~ /^raw_frees=/) { split($i, a, "="); frees=a[2] }
					}
					print allocs-frees; found++
				} END { if (found != 1 || allocs == "" || frees == "") exit 1 }' "$output.$repeat.stderr" > "$output.$repeat.live"
			done
			# Formatting the report allocates between sampling allocs and frees;
			# larger decimal counters can make the apparent balance decrease.
			# A leaked allocation per iteration would instead grow it across
			# the extra 96 calls, so require no increase rather than equality.
			before_live="$(cat "$output.1.live")"
			after_live="$(cat "$output.2.live")"
			if (( after_live > before_live )); then
				printf 'error: %s repeated union work leaked raw storage\n' "$backend" >&2
				cat "$output.1.stderr" "$output.2.stderr" >&2; exit 1
			fi
		fi
	done
	if [[ "$backends" == 'darwin-arm64 llvm' ]]; then
		for suffix in stdout stderr status; do cmp "$WORK/darwin-arm64-$sanitizer.$suffix" "$WORK/llvm-$sanitizer.$suffix"; done
	fi
	printf 'scalar unions: %s passed on %s with zero leaks\n' "$sanitizer" "$backends"
done

# Ownership of overlapping managed references is deliberately unsupported.
for kind in string error class list; do
	case "$kind" in
		string) declaration=''; field='string' ;;
		error) declaration=''; field='error' ;;
		class) declaration='class ManagedUnionObject { value:int64 }'; field='ManagedUnionObject' ;;
		list) declaration=''; field='[]int64' ;;
	esac
	source="$WORK/managed-$kind.meh"
	printf '%s\nunion BadOverlay { value:%s; bits:int64 }\nfn main() {}\n' "$declaration" "$field" > "$source"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$WORK/rejection-$backend-cache" \
			"$TIMEOUT" -k 5 30 "$MEHC" build "$source" --runtime full --static-runtime --static-stdlib \
			--stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$WORK/rejected-$backend" > "$WORK/rejection-$backend.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" == 0 || "$rc" == 124 || "$rc" == 137 ]] || \
			! grep -Fq "$source:2:1: error: union field 'value' cannot be a managed type" "$WORK/rejection-$backend.log"; then
			cat "$WORK/rejection-$backend.log" >&2; exit 1
		fi
	done
done
printf 'scalar unions: managed fields rejected promptly with source locations on both backends\n'
