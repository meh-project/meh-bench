#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261019/arm64-function-instructions-v3
first=$work/root-default-dynamic
out=$first/verified
[[ -s $first/bin/mehc && -f $first/source-check && -f $first/tool-check && ! -e $out ]]
[[ $(awk '/: FAILED$/ {n++} END {print n+0}' "$first/tool-check") == 2 ]]
rg -q '^/Users/orb/src/meh/mehc/libmeh_runtime.dylib: FAILED$' "$first/tool-check"
rg -q '^/Users/orb/src/meh/mehc/libmeh_std.dylib: FAILED$' "$first/tool-check"
cd "$root"
[[ $(git rev-parse HEAD) == "$(cat "$first/revision")" ]]
shasum -a 256 -c "$first/sources.sha256" > "$first/resume-source-before-check"
mkdir -p "$out/bin" "$out/lib"
cp "$first/bin/mehc" "$out/bin/mehc"
cp "$root/mehc/libmeh_runtime.dylib" "$root/mehc/libmeh_std.dylib" "$out/lib/"
shasum -a 256 "$0" "$work/root-default-build.sh" "$first/bin/mehc" "$out/bin/mehc" > "$out/producer-inputs.sha256"
printf 'Resume capture after successful main compiler build: original driver incorrectly guarded regenerated root dylibs as immutable inputs and staged old library copies. Original failed capture retained. Reuse built compiler, stage current libraries, compile only hello with existing cache, then capture the final library outputs and verify the matching set. Runtime libraries are build outputs, not pre-build immutable inputs. No compiler implementation change or performance claim.\n' > "$out/policy"
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_BACKEND MEH_BACKEND_OBJECT_ONLY
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$first/cache
if ! "$out/bin/mehc" build "$root/examples/basics/hello.meh" --stdlib "$root/stdlib" --runtime full --cpu generic -Obalanced --force -o "$out/bin/hello" > "$out/hello-build.log" 2>&1; then
 tail -n 70 "$out/hello-build.log" >&2; exit 1
fi
# Capture libraries after all build commands, including any dependency rebuild.
cp "$root/mehc/libmeh_runtime.dylib" "$root/mehc/libmeh_std.dylib" "$out/lib/"
cmp "$root/mehc/libmeh_runtime.dylib" "$out/lib/libmeh_runtime.dylib"
cmp "$root/mehc/libmeh_std.dylib" "$out/lib/libmeh_std.dylib"
shasum -a 256 "$out/bin/mehc" "$out/bin/hello" "$root/mehc/libmeh_runtime.dylib" "$root/mehc/libmeh_std.dylib" "$out/lib/"*.dylib > "$out/final-outputs.sha256"
otool -L "$out/bin/mehc" > "$out/dependencies.txt"
otool -L "$out/bin/hello" > "$out/hello-dependencies.txt"
rg -q '@rpath/libmeh_std\.dylib' "$out/dependencies.txt"
rg -q '@rpath/libmeh_runtime\.dylib' "$out/dependencies.txt"
"$out/bin/mehc" --version > "$out/version.stdout" 2> "$out/version.stderr"
[[ ! -s $out/version.stderr ]]
"$out/bin/mehc" check "$root/examples/basics/hello.meh" --stdlib "$root/stdlib" > "$out/check.stdout" 2> "$out/check.stderr"
"$out/bin/hello" > "$out/hello.stdout" 2> "$out/hello.stderr"
printf 'Meh.\n' > "$out/hello.expected"
cmp "$out/hello.expected" "$out/hello.stdout"
[[ ! -s $out/hello.stderr ]]
stat -f '%z' "$out/bin/mehc" > "$out/compiler-bytes.txt"
shasum -a 256 -c "$first/sources.sha256" > "$out/source-check"
shasum -a 256 -c "$out/producer-inputs.sha256" > "$out/producer-input-check"
shasum -a 256 -c "$out/final-outputs.sha256" > "$out/final-output-check"
[[ $(git rev-parse HEAD) == "$(cat "$first/revision")" ]]
printf 'fresh main compiler with default macOS dynamic linking and matching rebuilt dylibs passes version/check/hello, final artifact identities and source/producer/HEAD guards; first capture failure retained\n' > "$out/DONE"
cat "$out/dependencies.txt"
cat "$out/compiler-bytes.txt"
