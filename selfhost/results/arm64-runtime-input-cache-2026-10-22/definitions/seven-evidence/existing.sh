#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-runtime-input-cache
root=$main/.bench-work/worktrees/arm64-runtime-input-cache
[[ -f $base/validation/UNSUPPORTED-DONE && ! -e $base/EXISTING-DONE ]]
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE
shasum -a 256 "$0" "$base/mehc" "$root/tests/toolchain/darwin_arm64_runtime_cache_test.sh" "$root/tests/toolchain/darwin_arm64_runtime_pipeline_cache_test.sh" > "$base/existing-inputs.sha256"
for family in darwin_arm64_runtime_cache darwin_arm64_runtime_pipeline_cache; do
 (( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 85000000 < 3000000000 ))
 if ! gtimeout -k 5 240 bash "$root/tests/toolchain/${family}_test.sh" "$base/mehc" "$root/stdlib" > "$base/$family.log" 2>&1; then cat "$base/$family.log"; exit 1; fi
done
shasum -a 256 -c "$base/existing-inputs.sha256" > "$base/existing-inputs-after"
touch "$base/EXISTING-DONE"
