#!/usr/bin/env bash
set -euo pipefail
bench=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
root=${MEH_COMPILER_ROOT:-$bench/../meh}
export MEH_COMPILER_ROOT=$root MEH_BENCH_ROOT=$bench
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat >"$tmp/compiler" <<'STUB'
#!/bin/sh
set -eu
if [ "$1" = version ]; then echo 'mehc (test)'; exit; fi
if [ -n "${TEST_ARG_LOG:-}" ]; then printf '%s\n' "$@" >>"$TEST_ARG_LOG"; fi
printf '%s|%s|%s\n' "$0" "$MEH_CACHE_DIR" "$*" >>"$TEST_LOG"
[ "${TEST_FAIL:-}" != "$(basename "$0")" ] || { echo 'build diagnostic' >&2; exit 7; }
output=
while [ "$#" -gt 0 ]; do
	if [ "$1" = -o ]; then output=$2; shift; fi
	shift
done
[ "${TEST_MISSING:-}" != "$(basename "$output")" ] || exit 0
cp "$TEST_COMPILER" "$output"
chmod +x "$output"
if [ "${TEST_MISMATCH:-0}" = 1 ] && [ "$(basename "$output")" = third ]; then echo '# changed content' >>"$output"; fi
STUB
chmod +x "$tmp/compiler"
export TEST_COMPILER=$tmp/compiler TEST_LOG=$tmp/builds
# Exercise the final benchmark wrapper, including its timing-skip exit path.
: >"$TEST_LOG"
TMPDIR="$tmp" MEH_SELFHOST_SKIP_TIMING=1 MEHC="$TEST_COMPILER" \
	bash "$bench/selfhost/run.sh" >"$tmp/wrapper.log" 2>&1
[ "$(wc -l <"$TEST_LOG" | tr -d ' ')" = 3 ]
grep -qx 'timing: skipped' "$tmp/wrapper.log"

