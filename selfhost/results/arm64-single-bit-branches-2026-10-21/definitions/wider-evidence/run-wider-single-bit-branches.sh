#!/usr/bin/env bash
set -euo pipefail
tree=/tmp/meh-arm64-single-bit-branches-20261021
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches
out=$work/wider
old=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls
[[ -f $work/selfhost/DONE && ! -e $out ]] || { printf "missing candidate self-host proof or output already exists\n" >&2; exit 1; }
mkdir -p "$out/bin" "$out/lib" "$out/checks"
cd "$tree"
# Test-only changes leave compiled inputs unchanged; inventory new controls below.
awk '$2 !~ /^bench\//' "$work/selfhost/sources.sha256" > "$out/compiler-inputs.sha256"
shasum -a 256 -c "$out/compiler-inputs.sha256" > "$out/source-before-check"
git status --short > "$out/status-before"
git diff --binary > "$out/source-before.patch"
snapshot() {
	rg --files mehc stdlib scripts bench/darwin-arm64 tests -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' -g '*.sh' -g '*.pl' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
}
snapshot > "$out/inventory-before.sha256"
git rev-parse HEAD > "$out/revision"
cp "$work/selfhost/stages/third" "$out/bin/mehc"
cp "$work/../relative-rpaths/matched/lib/"*.dylib "$out/lib/"
compiler=$out/bin/mehc
shasum -a 256 "$0" "$compiler" "$out/lib/"*.dylib "$old/compiler.sh" "/tmp/meh-arm64-resume-20261020/bloat-review/coroutines-compact-rollback.sh" /tmp/meh-arm64-resume-20261019/llvm-ir-fragments/validation/controls/gzip-compiler.sh > "$out/tools.sha256"
shasum -a 256 "/tmp/meh-arm64-resume-20261020/bloat-review/canonical-object-storage/record-library-serial.sh" "$tree/tests/toolchain/darwin_arm64_record_library_abi_test.sh" "$tree/bench/darwin-arm64/check_canonical_object_storage.sh" "$tree/bench/darwin-arm64/canonical_object_storage/"*.meh "$tree/bench/darwin-arm64/canonical_object_storage/"*/main.meh "$tree/bench/darwin-arm64/canonical_object_storage/"*/oracle.c >> "$out/tools.sha256"
for name in opt llc clang clang++ llvm-mc llvm-strip llvm-objdump ld64.lld; do
	path=$(sh "$tree/scripts/llvm-tool.sh" "$name")
	shasum -a 256 "$path" >> "$out/tools.sha256"
done
(cd "$root"; git ls-files -z -- stdlib | xargs -0 shasum -a 256) > "$out/root-stdlib.sha256"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE_OUTPUT MEH_LEAK MEH_RUNTIME MEH_RUNTIME_LIB
ulimit -c 0
export MEH_VALIDATION_COMPILER=$compiler MEHC=$compiler MEH_CACHE_DIR=$out/cache MEH_ARM64_PIPELINE=neon
: > "$out/summary"
run() {
	local name=$1
	shift
	printf '%s\n' "$name" > "$out/current"
	if ! "$@" > "$out/checks/$name.log" 2>&1; then
		tail -n 60 "$out/checks/$name.log" >&2
		printf 'wider verification failed: %s\n' "$name" >&2
		return 1
	fi
	printf '%s passed\n' "$name" | tee -a "$out/summary"
}
run branch-family env MEHC="$old/compiler.sh" bash "$tree/bench/darwin-arm64/run.sh" check_scalar_local_cache check_condition_loops check_branch_scopes check_loop_induction_cache check_loop_state_cache check_constant_branches
run machine-pipeline bash "$tree/tests/toolchain/darwin_arm64_machine_pipeline_test.sh" "$compiler" "$root/stdlib"
run undefined-sanitiser sh "$tree/tests/toolchain/darwin_arm64_ubsan_test.sh" "$compiler" "$root/stdlib"
run address-sanitiser sh "$tree/tests/toolchain/darwin_arm64_asan_test.sh" "$compiler" "$root/stdlib"
run llvm-shared-c-abi env MEH_SHARED_BACKEND=llvm sh "$tree/tests/toolchain/llvm_shared_library_c_abi_test.sh" "$compiler" "$root/stdlib"
run direct-shared-c-abi env MEH_SHARED_BACKEND=darwin-arm64 sh "$tree/tests/toolchain/llvm_shared_library_c_abi_test.sh" "$compiler" "$root/stdlib"
run interface-library-abi env MEH_LIBRARY_TEST_JOBS=1 sh "$tree/tests/toolchain/darwin_arm64_interface_library_abi_test.sh" "$compiler" "$root/stdlib"
run closure-adapters bash "$tree/tests/toolchain/static_runtime_closure_symbols_test.sh" "$compiler" "$root/stdlib"
run profile-callback sh "$tree/tests/toolchain/profile_symbols_callback_test.sh" "$compiler" "$root/stdlib"
run coroutine-calls bash "$tree/tests/toolchain/captured_coroutine_scratch_test.sh" "$compiler" "$root/stdlib"
run coroutine-scopes bash "$tree/tests/toolchain/lexical_coroutine_scopes_test.sh" "$compiler" "$root/stdlib"
run coroutine-growth-cancel bash "/tmp/meh-arm64-resume-20261020/bloat-review/coroutines-compact-rollback.sh" "$compiler" "$out/coroutines"
run gzip-both env MEH_GZIP_CORE_BACKENDS="native llvm" bash "$tree/tests/gzip/gzip_differential_test.sh" "$old/compiler.sh"
[[ $(wc -l < "$out/summary") -eq 13 ]] || { printf "incomplete candidate correctness gates\n" >&2; exit 1; }
shasum -a 256 -c "$out/compiler-inputs.sha256" > "$out/source-after-check"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-after-check"
snapshot > "$out/inventory-after.sha256"
cmp "$out/inventory-before.sha256" "$out/inventory-after.sha256"
(cd "$root"; shasum -a 256 -c "$out/root-stdlib.sha256") > "$out/root-stdlib-after-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf "candidate correctness revision changed\n" >&2; exit 1; }
git diff --binary > "$out/source-after.patch"
cmp "$out/source-before.patch" "$out/source-after.patch"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
printf 'All thirteen affected single-bit-branch correctness families and closing source/tool/library/inventory/revision/status checks passed with the self-hosted third compiler. Object layout and relocation code are unchanged. Performance and promotion remain unproven.\n' > "$out/DONE"
