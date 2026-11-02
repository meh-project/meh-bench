#!/usr/bin/env bash
set -euo pipefail
tree=/Users/orb/src/meh
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261020/bloat-review/main-canonical-storage
out=$work/wider
old=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls
[[ -f $work/selfhost/DONE && ! -e $out ]]
mkdir -p "$out/bin" "$out/lib" "$out/checks"
cd "$tree"
shasum -a 256 -c "$work/sources.sha256" > "$out/source-before-check"
git rev-parse HEAD > "$out/revision"
cp "$work/selfhost/stages/third" "$out/bin/mehc"
cp "$work/../relative-rpaths/matched/lib/"*.dylib "$out/lib/"
compiler=$out/bin/mehc
shasum -a 256 "$0" "$compiler" "$out/lib/"*.dylib "$old/compiler.sh" "$old/coroutines.sh" /tmp/meh-arm64-resume-20261019/llvm-ir-fragments/validation/controls/gzip-compiler.sh > "$out/tools.sha256"
shasum -a 256 "/tmp/meh-arm64-resume-20261020/bloat-review/canonical-object-storage/record-library-serial.sh" "$tree/tests/toolchain/darwin_arm64_record_library_abi_test.sh" "$tree/bench/darwin-arm64/check_canonical_object_storage.sh" "$tree/bench/darwin-arm64/canonical_object_storage/"*.meh "$tree/bench/darwin-arm64/canonical_object_storage/"*/main.meh "$tree/bench/darwin-arm64/canonical_object_storage/"*/oracle.c >> "$out/tools.sha256"
for name in opt llc clang clang++ llvm-mc llvm-strip llvm-objdump ld64.lld; do
	path=$(sh "$tree/scripts/llvm-tool.sh" "$name")
	shasum -a 256 "$path" >> "$out/tools.sha256"
done
(cd "$root"; git ls-files -z -- stdlib | xargs -0 shasum -a 256) > "$out/root-stdlib.sha256"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE_OUTPUT MEH_LEAK MEH_RUNTIME MEH_RUNTIME_LIB
export MEH_VALIDATION_COMPILER=$compiler MEHC=$compiler MEH_CACHE_DIR=$out/cache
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
run canonical-focused env MEH_OBJECT_STORAGE_SANITIZERS="none address undefined thread" MEHC="$compiler" bash "$tree/bench/darwin-arm64/check_canonical_object_storage.sh"
run scalar-unions bash "$tree/bench/darwin-arm64/check_scalar_unions.sh"
run scalar-union-initialisers bash "$tree/bench/darwin-arm64/check_scalar_union_initialisers.sh"
run flat-record-unions bash "$tree/bench/darwin-arm64/check_flat_record_unions.sh"
run relative-library-paths bash "$tree/tests/toolchain/darwin_arm64_relative_library_paths_test.sh" "$compiler" "$root/stdlib" "$out/lib"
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
run coroutine-growth-cancel bash "$old/coroutines.sh" "$compiler" "$out/coroutines"
run gzip-direct env MEH_BACKEND= bash "$tree/tests/gzip/gzip_differential_test.sh" "$old/compiler.sh"
run gzip-llvm env MEH_BACKEND=llvm bash "$tree/tests/gzip/gzip_differential_test.sh" "$old/compiler.sh"
run raw-volatile sh "$tree/tests/toolchain/darwin_arm64_raw_volatile_test.sh" "$compiler" "$root/stdlib"
run record-library-static sh "/tmp/meh-arm64-resume-20261020/bloat-review/canonical-object-storage/record-library-serial.sh" "$compiler" "$root/stdlib"
run record-library-shared env MEH_RECORD_LIBRARY_KIND=shared sh "/tmp/meh-arm64-resume-20261020/bloat-review/canonical-object-storage/record-library-serial.sh" "$compiler" "$root/stdlib"
run c-extern-tuple-records sh "$tree/tests/toolchain/darwin_arm64_c_extern_tuple_records_test.sh" "$compiler" "$root/stdlib"
[[ $(wc -l < "$out/summary") -eq 22 ]]
shasum -a 256 -c "$work/sources.sha256" > "$out/source-after-check"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-after-check"
(cd "$root"; shasum -a 256 -c "$out/root-stdlib.sha256") > "$out/root-stdlib-after-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")"  ]]
git diff --binary > "$out/source-after.patch"
cmp "$work/selfhost/source-before.patch" "$out/source-after.patch"
printf 'All twenty-two wider correctness gates and source/tool/library/producer/HEAD checks passed. Independent main storage candidate only; no experimental import policy is promoted.\n' > "$out/DONE"
