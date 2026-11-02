#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261019/arm64-function-instructions-v3
out=$work/root-default-dynamic
builder=$work/validation/selfhost/third
[[ -f $work/validation/VALIDATED && ! -e $out && -x $builder ]]
cd "$root"
git diff --exit-code f75282b15519ad0932974878d85110c89035a0ff HEAD -- mehc stdlib tests/toolchain/fixtures/arm64_machine_unit.meh tests/toolchain/fixtures/arm64_machine_allocation_unit.meh
mkdir -p "$out/bin" "$out/lib"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/worktree-status"
(cd "$root" && git ls-files -z --cached --others --exclude-standard -- mehc stdlib tests bench | xargs -0 shasum -a 256) > "$out/sources.sha256"
cp "$root/mehc/libmeh_runtime.dylib" "$root/mehc/libmeh_std.dylib" "$out/lib/"
shasum -a 256 "$0" "$builder" "$root/mehc/libmeh_runtime.dylib" "$root/mehc/libmeh_std.dylib" "$out/lib/"*.dylib > "$out/tools.sha256"
printf 'Fresh main-source default Darwin ARM64 linking smoke. Full runtime, balanced, generic CPU, no static-runtime/static-stdlib flags. Current validated third-generation compiler is the producer. Libraries copied from recorded project artifacts into normal sibling lib layout. No producer/whole-build speed claim. Dynamic dependencies do not prove that all direct stdlib duplication is eliminated.\n' > "$out/policy"
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_BACKEND MEH_BACKEND_OBJECT_ONLY
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache
if ! "$builder" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --cpu generic -Obalanced --force -o "$out/bin/mehc" > "$out/build.log" 2>&1; then
 tail -n 70 "$out/build.log" >&2; exit 1
fi
otool -L "$out/bin/mehc" > "$out/dependencies.txt"
rg -q '@rpath/libmeh_std\.dylib' "$out/dependencies.txt"
rg -q '@rpath/libmeh_runtime\.dylib' "$out/dependencies.txt"
"$out/bin/mehc" --version > "$out/version.stdout" 2> "$out/version.stderr"
[[ ! -s $out/version.stderr ]]
"$out/bin/mehc" check "$root/examples/basics/hello.meh" --stdlib "$root/stdlib" > "$out/check.stdout" 2> "$out/check.stderr"
if ! "$out/bin/mehc" build "$root/examples/basics/hello.meh" --stdlib "$root/stdlib" --runtime full --cpu generic --force -o "$out/bin/hello" > "$out/hello-build.log" 2>&1; then
 tail -n 70 "$out/hello-build.log" >&2; exit 1
fi
"$out/bin/hello" > "$out/hello.stdout" 2> "$out/hello.stderr"
printf 'Meh.\n' > "$out/hello.expected"
cmp "$out/hello.expected" "$out/hello.stdout"
[[ ! -s $out/hello.stderr ]]
shasum -a 256 "$out/bin/mehc" "$out/bin/hello" > "$out/output.sha256"
stat -f '%z' "$out/bin/mehc" > "$out/compiler-bytes.txt"
shasum -a 256 -c "$out/sources.sha256" > "$out/source-check"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-check"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]]
printf 'fresh main-source compiler builds and runs under default macOS dynamic linking; both expected Meh dylibs recorded, version/check/hello pass, source/tool/HEAD checks pass\n' > "$out/DONE"
cat "$out/dependencies.txt"
