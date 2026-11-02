#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/arena-commit-batch
checkout="$out/install-worktree"
prefix="$out/install"
mkdir "$out/protection"
cp "$root/mehc/meh_runtime.h" "$root/mehc/meh_std.h" "$checkout/mehc/"
snapshot() { (cd "$1"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
snapshot "$root" > "$out/protection/root-before.sha256"
snapshot "$checkout" > "$out/protection/checkout-before.sha256"
cmp "$out/protection/root-before.sha256" "$out/protection/checkout-before.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/install-cache"
cd "$checkout"
if ! "$out/fixpoint/third" install . --stdlib "$checkout/stdlib" --prefix "$prefix" -Obalanced --force > "$out/install.log" 2>&1; then cat "$out/install.log" >&2; exit 1; fi
echo 'isolated compiler/tool/library installation passed'
compiler="$prefix/bin/mehc"
stdlib="$prefix/stdlib"
"$compiler" doctor > "$out/install-doctor.log" 2>&1
cmp "$root/stdlib/runtime/coro_arena.meh" "$stdlib/runtime/coro_arena.meh"
shasum -a 256 "$compiler" "$prefix/lib/"*.dylib > "$out/protection/toolchain.sha256"
for name in darwin_arm64_asan darwin_arm64_ubsan direct_tsan tsan_stack_reuse; do
 echo "$name started"
 if ! bash "$root/tests/toolchain/${name}_test.sh" "$compiler" "$stdlib" > "$out/protection/$name.log" 2>&1; then cat "$out/protection/$name.log" >&2; exit 1; fi
 echo "$name passed"
 echo passed > "$out/protection/$name.PASS"
done
if ! TSAN_BACKEND=darwin-arm64 bash "$root/tests/toolchain/tsan_stack_reuse_test.sh" "$compiler" "$stdlib" > "$out/protection/tsan_stack_reuse_native.log" 2>&1; then cat "$out/protection/tsan_stack_reuse_native.log" >&2; exit 1; fi
echo passed > "$out/protection/tsan_stack_reuse_native.PASS"
snapshot "$root" > "$out/protection/root-after.sha256"
snapshot "$checkout" > "$out/protection/checkout-after.sha256"
cmp "$out/protection/root-before.sha256" "$out/protection/root-after.sha256"
cmp "$out/protection/checkout-before.sha256" "$out/protection/checkout-after.sha256"
shasum -a 256 -c "$out/protection/toolchain.sha256" > "$out/protection/toolchain-validation"
echo complete > "$out/protection/DONE"
