#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc || true)}"
TIMEOUT="$(command -v timeout || command -v gtimeout || true)"
[[ -x "$MEHC" && -n "$TIMEOUT" ]] || { printf 'error: set MEHC to a current compiler and install timeout\n' >&2; exit 1; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/meh-canonical-object-storage.XXXXXX")"
cleanup() {
	local rc=$?
	if [[ "$rc" == 0 ]]; then rm -rf "$WORK"
	else printf 'preserving failed canonical object checks: %s\n' "$WORK" >&2; fi
}
trap cleanup EXIT

printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$WORK/expected.stderr"
for sanitizer in ${MEH_OBJECT_STORAGE_SANITIZERS:-none}; do
	for fixture in class record-bridge closure inline-roots inline-child-writes wide-inline-boundary; do
		case "$fixture" in
			class) source="$DIR/canonical_object_storage/class/main.meh"; expected='canonical class slots ok' ;;
			record-bridge) source="$DIR/canonical_object_storage/record-bridge/main.meh"; expected='canonical record bridge ok' ;;
			closure) source="$DIR/canonical_object_storage/closure/main.meh"; expected='canonical closure capture ok' ;;
			inline-roots) source="$DIR/canonical_object_storage/inline-roots.meh"; expected='inline roots ok' ;;
			inline-child-writes) source="$DIR/canonical_object_storage/inline-child-writes.meh"; expected='inline child writes ok' ;;
			wide-inline-boundary) source="$DIR/canonical_object_storage/wide-inline-boundary.meh"; expected='wide inline boundary ok' ;;
		esac
		backends='darwin-arm64 llvm'
		# LLVM has existing union-list and nested-child lvalue defects. Keep
		# these direct regressions explicit; the native layout oracles use both.
		case "$fixture" in inline-roots|inline-child-writes) backends=darwin-arm64 ;; esac
		backends="${MEH_OBJECT_STORAGE_BACKENDS:-$backends}"
		for backend in $backends; do
			output="$WORK/$fixture-$backend-$sanitizer"
			flags=(--stdlib "$MEH_COMPILER_ROOT/stdlib" --opt=balanced --cpu generic --runtime full --static-runtime --static-stdlib --force)
			if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
			if ! env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$output-cache" \
				"$TIMEOUT" -k 5 180 "$MEHC" build "$source" "${flags[@]}" -o "$output" > "$output.build.log" 2>&1; then
				cat "$output.build.log" >&2; exit 1
			fi
			set +e
			MEH_LEAK=1 "$TIMEOUT" -k 5 30 "$output" > "$output.stdout" 2> "$output.stderr"
			rc=$?
			set -e
			printf '%s\n' "$rc" > "$output.status"
			printf '%s\n' "$expected" > "$output.expected.stdout"
			if [[ "$rc" != 0 ]] || ! cmp -s "$output.expected.stdout" "$output.stdout" || ! cmp -s "$WORK/expected.stderr" "$output.stderr"; then
				printf 'error: %s %s (%s) returned %s or unexpected output\n' "$backend" "$fixture" "$sanitizer" "$rc" >&2
				cat "$output.stdout" "$output.stderr" >&2; exit 1
			fi
			if [[ "$fixture" == inline-roots && "$sanitizer" == none ]]; then
				# Object leak reports exclude raw record allocations. More work
				# must not leave more raw owners alive after shutdown.
				for repeat in 1 2; do
					if ! MEH_OBJECT_REPEAT="$repeat" MEH_MEMORY_STATS=1 MEH_LEAK=1 \
						"$TIMEOUT" -k 5 30 "$output" > "$output.$repeat.stdout" 2> "$output.$repeat.stderr"; then
						cat "$output.$repeat.stdout" "$output.$repeat.stderr" >&2; exit 1
					fi
					cmp "$output.expected.stdout" "$output.$repeat.stdout"
					sed '/^meh memory stats: /d' "$output.$repeat.stderr" > "$output.$repeat.filtered"
					cmp "$WORK/expected.stderr" "$output.$repeat.filtered"
					awk '/^meh memory stats:/ {
						for (i=1; i<=NF; i++) {
							if ($i ~ /^raw_allocs=/) { split($i, a, "="); allocs=a[2] }
							if ($i ~ /^raw_frees=/) { split($i, a, "="); frees=a[2] }
						}
						print allocs-frees; found++
					} END { if (found != 1 || allocs == "" || frees == "") exit 1 }' "$output.$repeat.stderr" > "$output.$repeat.live"
				done
				if (( $(cat "$output.2.live") > $(cat "$output.1.live") )); then
					printf 'error: repeated inline reads leaked raw storage\n' >&2; exit 1
				fi
			fi
		done
	done
	printf 'canonical object storage: %s passed\n' "$sanitizer"
done
