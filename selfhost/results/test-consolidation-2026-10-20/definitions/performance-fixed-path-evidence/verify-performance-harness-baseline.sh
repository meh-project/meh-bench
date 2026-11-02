#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-arm64-resume-20261020/bloat-review/performance-harness-baseline
if bash "$out/tree/tests/bench/performance_fixture_selection_test.sh" > "$out/test.log" 2>&1; then
 echo 'old harness incorrectly passed new fixed-path controls' >&2; exit 1
fi
rg -q -F 'error: accepted a stale active image' "$out/test.log"
printf 'Old harness fails the new fixed-path controls at the expected stale-image assertion.\n' | tee "$out/DONE"
