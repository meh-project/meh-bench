#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Bridge differential: builds every deterministic example two ways and compares
# the program output and exit code.
#
#   stage1:  the C++ bootstrap compiler builds <file.meh>
#   stage2:  the self-hosted Meh compiler builds <file.meh>
#
# This keeps the two compiler implementations honest while the language and
# runtime evolve. Skipped programs are those whose output is nondeterministic
# (dates, timestamps, network, coroutine scheduling order), or whose source
# deliberately exercises an incomplete compiler feature.
set -uo pipefail

MEH="${MEH:-$MEH_BOOTSTRAP_ROOT/mehc}"
MEHC="${MEHC:-mehc}"
. "$MEH_BENCH_ROOT/compiler.sh"
export MEH_RUNTIME="$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

bench_resolve_compiler MEH || exit 1
bench_resolve_compiler MEHC || exit 1
bench_report_compiler "stage1" "$MEH"
bench_report_compiler "stage2" "$MEHC"

stage1_cache="$TMP/cache-stage1"
stage2_cache="$TMP/cache-stage2"
mkdir -p "$stage1_cache" "$stage2_cache"

grep -rL "@inc" "$ROOT/examples" --include=*.meh | sort >"$TMP/corpus"

skip="examples/basics/formatting.meh examples/basics/system.meh examples/build/buildblock.meh
examples/memory/pool.meh examples/memory/pool_large_alloc.meh examples/memory/pool_loop_concat.meh
examples/types/defer.meh
examples/concurrency/chanfree.meh examples/concurrency/channel_close.meh examples/concurrency/channel_loop_stress.meh
examples/concurrency/coroutines.meh examples/concurrency/coroutine_stress.meh examples/concurrency/mutex.meh examples/concurrency/mutex_defer.meh
examples/concurrency/select.meh examples/concurrency/server_chat.meh examples/concurrency/server_queue.meh examples/concurrency/server_web.meh
examples/concurrency/stack_depth.meh examples/concurrency/waitgroup.meh
examples/io/http_client.meh examples/io/http_get.meh examples/io/https_get.meh examples/io/progress.meh"

pass=0
fail=0
skipcount=0
total=0
failures=""
while IFS= read -r file; do
	total=$((total + 1))
	case "$skip" in
		*"$file"*) skipcount=$((skipcount + 1)); continue ;;
	esac
	rel="${file#$ROOT/}"
	case "$skip" in
		*"$rel"*) skipcount=$((skipcount + 1)); continue ;;
	esac
	# Skip libraries: a project with no entry point builds an archive, not a
	# runnable binary. Remove any stale binaries from the previous iteration.
	rm -f "$TMP/stage1" "$TMP/stage2"
	MEH_CACHE_DIR="$stage1_cache" "$MEH" build "$file" -o "$TMP/stage1" --force >/dev/null 2>&1
	rc1=$?
	MEH_CACHE_DIR="$stage2_cache" "$MEHC" build "$file" -o "$TMP/stage2" --force >/dev/null 2>&1
	rc2=$?
	if [ $rc1 -ne 0 ] || [ $rc2 -ne 0 ]; then
		fail=$((fail + 1)); failures="$failures
  $file (stage1 build $rc1, stage2 build $rc2)"; continue
	fi
	if [ ! -x "$TMP/stage1" ] || [ ! -x "$TMP/stage2" ]; then skipcount=$((skipcount + 1)); continue; fi
	( cd "$(dirname "$file")" && timeout 10 "$TMP/stage1" >"$TMP/out1" 2>&1 ); rc1=$?
	( cd "$(dirname "$file")" && timeout 10 "$TMP/stage2" >"$TMP/out2" 2>&1 ); rc2=$?
	if [ $rc1 -eq $rc2 ] && cmp -s "$TMP/out1" "$TMP/out2"; then
		pass=$((pass + 1))
	else
		fail=$((fail + 1))
		failures="$failures
	  $file (output or exit $rc1 vs $rc2)"
	fi
done <"$TMP/corpus"

echo "bridge: $pass matched, $fail diverged, $skipcount skipped ($total total)"
if [ $fail -gt 0 ]; then
	printf '%s\n' "$failures"
	exit 1
fi
