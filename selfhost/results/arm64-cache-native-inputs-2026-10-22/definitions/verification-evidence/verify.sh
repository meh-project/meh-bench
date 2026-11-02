#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-cache-assets
[[ -f $base/BUILT && ! -e $base/VERIFIED ]]
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_RUNTIME MEH_RUNTIME_LIB MEH_LLVM_PREFIX
shasum -a 256 "$0" "$base/mehc" "$root/tests/toolchain/cache_transitive_test.sh" "$root/tests/toolchain/darwin_arm64_runtime_cache_test.sh" "$root/tests/toolchain/darwin_arm64_runtime_pipeline_cache_test.sh" > "$base/verification-inputs.sha256"
for backend in direct llvm; do
 export MEH_BACKEND=
 [[ $backend != llvm ]] || export MEH_BACKEND=llvm
 (( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 ))
 if ! gtimeout -k 5 180 bash "$root/tests/toolchain/cache_transitive_test.sh" "$base/mehc" "$root/stdlib" > "$base/transitive-$backend.log" 2>&1; then cat "$base/transitive-$backend.log"; exit 1; fi
done
unset MEH_BACKEND
for family in darwin_arm64_runtime_cache darwin_arm64_runtime_pipeline_cache; do
 (( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 85000000 < 3000000000 ))
 if ! gtimeout -k 5 240 bash "$root/tests/toolchain/${family}_test.sh" "$base/mehc" "$root/stdlib" > "$base/$family.log" 2>&1; then cat "$base/$family.log"; exit 1; fi
done
for kind in asm c; do
 bash "$base/reproduce.sh" "$base/mehc" fixed "$kind" > "$base/fixed-$kind-driver.log" 2>&1
done
shasum -a 256 -c "$base/verification-inputs.sha256" > "$base/verification-inputs-after"
touch "$base/VERIFIED"
