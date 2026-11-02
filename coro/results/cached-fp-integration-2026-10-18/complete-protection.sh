#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/coro-loop-cache
checkout="$work/install-worktree"
prefix="$work/install"
out="$work/broad-validation"
cp "$root/mehc/meh_runtime.h" "$root/mehc/meh_std.h" "$checkout/mehc/" 
(cd "$checkout"; shasum -a 256 -c "$work/source-inplace.sha256") > "$out/install-source-validation-before"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$work/install-cache"
cd "$checkout"
if ! "$work/inplace-fixpoint/third" install . --stdlib "$checkout/stdlib" --prefix "$prefix" -Obalanced --force > "$work/install.log" 2>&1; then cat "$work/install.log" >&2; exit 1; fi
echo 'isolated compiler/tool/library installation passed'
compiler="$prefix/bin/mehc"
stdlib="$prefix/stdlib"
shasum -a 256 "$compiler" "$prefix/lib/"*.dylib > "$out/protection-toolchain.sha256"
for name in darwin_arm64_asan darwin_arm64_ubsan direct_tsan darwin_arm64_machine_pipeline darwin_arm64_runtime_pipeline_cache; do
 echo "$name: started"
 if ! bash "$root/tests/toolchain/${name}_test.sh" "$compiler" "$stdlib" > "$out/checks/$name.log" 2>&1; then cat "$out/checks/$name.log" >&2; exit 1; fi
 echo "$name: passed"; echo passed > "$out/checks/$name.PASS"
done
(cd "$root"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$out/root-after.sha256"
cmp "$out/root-before.sha256" "$out/root-after.sha256"
(cd "$checkout"; shasum -a 256 -c "$work/source-inplace.sha256") > "$out/install-source-validation-after"
shasum -a 256 -c "$out/protection-toolchain.sha256" > "$out/protection-toolchain-validation"
shasum -a 256 -c "$out/builders.sha256" > "$out/builder-validation"
echo complete > "$out/DONE"
