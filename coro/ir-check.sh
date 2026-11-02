#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Check the compiler decisions used by the coroutine benchmark hot paths.
set -euo pipefail

MEHC="${MEHC:-mehc}"
if [ ! -x "$MEHC" ]; then
	command -v "$MEHC" >/dev/null 2>&1 || { echo "error: mehc not found (set MEHC)" >&2; exit 1; }
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export MEH_RUNTIME="${MEH_RUNTIME:-$MEH_BOOTSTRAP_ROOT/v0/runtime/meh_runtime.cpp}"
export MEH_CACHE_DIR="${MEH_CACHE_DIR:-$TMP/cache}"

"$MEHC" emit-ir "$MEH_BENCH_ROOT/coro/meh/spawnburst.meh" --profile-symbols -o "$TMP/spawnburst.ll" --force >/dev/null
"$MEHC" emit-ir "$MEH_BENCH_ROOT/coro/meh/select.meh" --profile-symbols -o "$TMP/select.ll" --force >/dev/null
"$MEHC" emit-ir "$ROOT/tests/concurrency/detached_managed.meh" --profile-symbols -o "$TMP/managed.ll" --force >/dev/null

rg -q 'call void @mehfn\.spawnDetachedRaw\(' "$TMP/spawnburst.ll" \
	|| { echo "error: trivial spawn did not use direct lowering" >&2; exit 1; }
rg -q 'call i64 @mehfn\.chanSelectTwo\(' "$TMP/select.ll" \
	|| { echo "error: two-case select did not use specialised lowering" >&2; exit 1; }
rg -q 'call i64 @mehfn\.spawnScoped\(' "$TMP/managed.ll" \
	|| { echo "error: managed spawn did not keep packed lowering" >&2; exit 1; }

echo "coroutine IR checks passed: direct spawn and two-case select"
