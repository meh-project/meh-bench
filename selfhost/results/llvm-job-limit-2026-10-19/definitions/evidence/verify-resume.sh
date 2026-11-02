#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-llvm-job-limit-20261019
base=/tmp/meh-arm64-resume-20261019
work=$base/llvm-job-limit
built=$work/build-formatted
out=$work/validation
compiler=$built/bin/candidate
[[ -f $work/PROFILED && -f $work/llc-pairs/DONE && -d $out && ! -f $out/VALIDATED ]]
printf '%s\n' process-helper closure-adapters profile-callback llvm-shared-c-abi direct-shared-c-abi coroutine-calls coroutine-scopes | sed 's/$/ passed/' > "$out/expected-prior-summary"
cmp "$out/expected-prior-summary" "$out/summary"
[[ $(git -C "$root" rev-parse HEAD) == "$(cat "$out/main-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/tree-revision")" ]]
cd "$root"
shasum -a 256 -c "$built/main-after.sha256" > "$out/resume-main-before-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$out/resume-tree-before-check"
shasum -a 256 -c "$built/builders.sha256" > "$out/resume-builders-before-check"
git rev-parse HEAD > "$out/main-revision"
git -C "$tree" rev-parse HEAD > "$out/tree-revision"
shasum -a 256 "$0" "$work/coroutine-controls.sh" "$compiler" "$base/llvm-ir-fragments/validation/controls/gzip-compiler.sh" > "$out/resumed-tools.sha256"
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
export MEH_LLVM_JOBS=4 MEH_LLVM_SHARDS=10 MEH_ARM64_PIPELINE=neon
run() {
 local name=$1
 shift
 printf '%s\n' "$name" > "$out/stage"
 if ! "$@" > "$out/checks/$name.log" 2>&1; then
  tail -n 65 "$out/checks/$name.log" >&2
  printf 'validation failed: %s\n' "$name" >&2
  return 1
 fi
 printf '%s passed\n' "$name" | tee -a "$out/summary"
}
run coroutine-growth-cancel bash "$work/coroutine-controls.sh" "$compiler" "$out/coroutine-controls"
run llvm-thread-sanitiser sh "$tree/tests/toolchain/llvm_private_runtime_tsan_test.sh" "$compiler" "$root/stdlib"
run workloads env MEH_PERF_CPU=generic MEH_PERF_BASELINE_CPU=generic MEH_PERF_CANDIDATE_PIPELINE=neon MEH_PERF_BASELINE_PIPELINE=neon \
 bash "$root/bench/darwin-arm64/performance/run.sh" prepare "$compiler" "$out/workloads" "$built/bin/predecessor"
export MEH_VALIDATION_COMPILER=$compiler
run gzip-direct env MEH_BACKEND= bash "$tree/tests/gzip/gzip_differential_test.sh" "$base/llvm-ir-fragments/validation/controls/gzip-compiler.sh"
run gzip-llvm env MEH_BACKEND=llvm bash "$tree/tests/gzip/gzip_differential_test.sh" "$base/llvm-ir-fragments/validation/controls/gzip-compiler.sh"
printf 'selfhost\n' > "$out/stage"
export SELFHOST_SCRIPTS_DIR=$root/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
MEH_SELFHOST_STATIC=1 MEH_SELFHOST_CPU=generic selfhost_verify "$tree" "$compiler" "$out/selfhost" > "$out/selfhost.log" 2>&1
shasum -a 256 -c "$built/main-after.sha256" > "$out/main-after-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$out/tree-after-check"
shasum -a 256 -c "$built/builders.sha256" > "$out/builders-after-check"
shasum -a 256 -c "$out/resumed-tools.sha256" > "$out/resumed-tool-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/main-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/tree-revision")" ]]
printf 'bounded LLVM process, native/LLVM ABI, coroutine, workload, gzip and fresh static self-host checks passed; final evidence/default compiler-cost review remains\n' > "$out/VALIDATED"
