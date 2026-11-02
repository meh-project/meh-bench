#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/arena-commit-batch
compiler=/tmp/meh-codegen-overhaul/coro-loop-cache/root-fixpoint/third
[[ -s $out/control201/DONE ]]
mkdir "$out/safety"
for test in toolchain/darwin_arm64_coroutine_arguments_test.sh toolchain/darwin_arm64_coroutine_leaf_allocation_test.sh concurrency/coroutine_benchmark_controls_test.sh; do
 name=$(basename "$test" .sh)
 echo "Running $name"
 if ! bash "$root/tests/$test" "$compiler" "$out/stdlib" > "$out/safety/$name.log" 2>&1; then cat "$out/safety/$name.log" >&2; exit 1; fi
 echo "$name passed"
done
echo 'three targeted suites passed' > "$out/safety/CORE-DONE"
