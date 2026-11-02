#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-coro-scalar-inline-20261018
for suite in darwin_arm64_coroutine_leaf_allocation darwin_arm64_coroutine_arguments; do
 if ! bash "$root/tests/toolchain/${suite}_test.sh" "$out/candidate" "$root/stdlib" > "$out/$suite.log" 2>&1; then cat "$out/$suite.log"; exit 1; fi
 echo "$suite passed"
done
