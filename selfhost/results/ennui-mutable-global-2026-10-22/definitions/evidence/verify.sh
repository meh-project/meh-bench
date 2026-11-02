#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=$root/.bench-work/evidence/ennui-mutable-global
compiler=$out/compiler/third
cd "$root"
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 )) || exit 1
mkdir -p "$out/sdk/tools" "$out/sdk/abi" "$out/test-tmp"
sdk=/Users/orb/src/Ennui/sdk
shasum -a 256 "$sdk/tools/pooka.rb" "$sdk/abi/definitions.json" "$sdk/contract.json" > "$out/sdk-inputs.sha256"
cp "$sdk/tools/pooka.rb" "$out/sdk/tools/"
cp "$sdk/abi/definitions.json" "$out/sdk/abi/"
cp "$sdk/contract.json" "$out/sdk/"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/test-cache TMPDIR=$out/test-tmp MEH_COMPILER=$compiler ENNUI_SDK=$out/sdk
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
"$compiler" build "$out/entry.meh" --stdlib "$root/stdlib" --target ennui/arm64 --cpu cortex-a76 --runtime none --format encl3 --entry mehfn.Entry --verbose -O2 -o "$out/after" > "$out/after.log" 2>&1
bash tests/toolchain/ennui_pooka_test.sh > "$out/ennui-pooka.log" 2>&1
bash tests/toolchain/freestanding_elf_test.sh > "$out/freestanding-elf.log" 2>&1
for backend in native llvm; do
 backend_option=; [[ $backend != llvm ]] || backend_option=llvm
 MEH_BACKEND=$backend_option "$compiler" build "$root/tests/toolchain/globals.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O2 -o "$out/globals-$backend" > "$out/globals-$backend.log" 2>&1
 gtimeout -k 5 15 "$out/globals-$backend" > "$out/globals-$backend.stdout" 2> "$out/globals-$backend.stderr"
 printf 'module globals ok\n' > "$out/globals-expected.stdout"
 cmp "$out/globals-expected.stdout" "$out/globals-$backend.stdout"
 [[ ! -s $out/globals-$backend.stderr ]] || exit 1
done
shasum -a 256 -c "$out/sdk-inputs.sha256" > "$out/sdk-inputs-after"
shasum -a 256 -c "$out/sources.sha256" > "$out/verified-sources-after"
touch "$out/VERIFIED"
