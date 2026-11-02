#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-function-instructions-v3-20261019
base=/tmp/meh-arm64-resume-20261019
work=$base/arm64-function-instructions-v3
built=$work/preparation
out=$work/validation
compiler=$built/bin/mehc
[[ -f $work/MEASURED && -f $work/CONTINUE_VALIDATION && ! -e $out ]]
mkdir -p "$out/checks"
cd "$root"
shasum -a 256 -c "$built/main-after.sha256" > "$out/main-before-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$out/tree-before-check"
shasum -a 256 -c "$built/builders.sha256" > "$out/builders-before-check"
shasum -a 256 -c "$work/actual-tools.sha256" > "$out/actual-tools-before-check"
git rev-parse HEAD > "$out/main-revision"
git -C "$tree" rev-parse HEAD > "$out/tree-revision"
shasum -a 256 "$0" "$work/coroutine-controls.sh" "$compiler" "$base/llvm-ir-fragments/validation/controls/gzip-compiler.sh" > "$out/tools.sha256"
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
export MEH_ARM64_PIPELINE=neon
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
run allocation-abi bash "$tree/tests/toolchain/darwin_arm64_allocation_test.sh" "$compiler" "$root/stdlib"
run machine-pipeline bash "$tree/tests/toolchain/darwin_arm64_machine_pipeline_test.sh" "$compiler" "$root/stdlib"
run coroutine-leaf-allocation bash "$tree/tests/toolchain/darwin_arm64_coroutine_leaf_allocation_test.sh" "$compiler" "$root/stdlib"
run undefined-sanitiser sh "$tree/tests/toolchain/darwin_arm64_ubsan_test.sh" "$compiler" "$root/stdlib"
run address-sanitiser sh "$tree/tests/toolchain/darwin_arm64_asan_test.sh" "$compiler" "$root/stdlib"
run closure-adapters bash "$tree/tests/toolchain/static_runtime_closure_symbols_test.sh" "$compiler" "$root/stdlib"
run profile-callback sh "$tree/tests/toolchain/profile_symbols_callback_test.sh" "$compiler" "$root/stdlib"
run llvm-shared-c-abi env MEH_SHARED_BACKEND=llvm sh "$tree/tests/toolchain/llvm_shared_library_c_abi_test.sh" "$compiler" "$root/stdlib"
run direct-shared-c-abi env MEH_SHARED_BACKEND=darwin-arm64 sh "$tree/tests/toolchain/llvm_shared_library_c_abi_test.sh" "$compiler" "$root/stdlib"
run coroutine-calls bash "$tree/tests/toolchain/captured_coroutine_scratch_test.sh" "$compiler" "$root/stdlib"
run coroutine-scopes bash "$tree/tests/toolchain/lexical_coroutine_scopes_test.sh" "$compiler" "$root/stdlib"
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
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-check"
shasum -a 256 -c "$work/actual-tools.sha256" > "$out/actual-tools-after-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/main-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/tree-revision")" ]]
printf 'instruction sharing allocation/frame, native/LLVM ABI, coroutine, workload, gzip and fresh static self-host checks passed; measured net benefit and profiling review still required\n' > "$out/VALIDATED"
