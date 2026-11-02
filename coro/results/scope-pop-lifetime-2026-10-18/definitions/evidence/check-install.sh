#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/scope-pop-production-check
checkout=/tmp/meh-codegen-overhaul/scope-pop-install-source/checkout
prefix="$out/install"
mkdir "$out/installation"
cp "$root/mehc/meh_runtime.h" "$root/mehc/meh_std.h" "$checkout/mehc/"
snapshot() { (cd "$1"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
snapshot "$root" > "$out/installation/root-before.sha256"
snapshot "$checkout" > "$out/installation/checkout-before.sha256"
cmp "$out/installation/root-before.sha256" "$out/installation/checkout-before.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/install-cache"
cd "$checkout"
if ! "$out/fixpoint/third" install . --stdlib "$checkout/stdlib" --prefix "$prefix" -Obalanced --force > "$out/installation/install.log" 2>&1; then cat "$out/installation/install.log" >&2; exit 1; fi
echo 'isolated compiler/tool/library installation passed'
compiler="$prefix/bin/mehc"
stdlib="$prefix/stdlib"
"$compiler" doctor > "$out/installation/doctor.log" 2>&1
for file in coro_arena.meh coro.meh chan.meh; do cmp "$root/stdlib/runtime/$file" "$stdlib/runtime/$file"; done
shasum -a 256 "$compiler" "$prefix/lib/"*.dylib > "$out/installation/toolchain.sha256"
if ! bash "$root/tests/toolchain/darwin_arm64_asan_test.sh" "$compiler" "$stdlib" > "$out/installation/asan.log" 2>&1; then cat "$out/installation/asan.log" >&2; exit 1; fi
echo 'installed ASan controls passed'
echo passed > "$out/installation/asan.PASS"
snapshot "$root" > "$out/installation/root-after.sha256"
snapshot "$checkout" > "$out/installation/checkout-after.sha256"
cmp "$out/installation/root-before.sha256" "$out/installation/root-after.sha256"
cmp "$out/installation/checkout-before.sha256" "$out/installation/checkout-after.sha256"
shasum -a 256 -c "$out/installation/toolchain.sha256" > "$out/installation/toolchain-validation"
echo complete > "$out/installation/DONE"
