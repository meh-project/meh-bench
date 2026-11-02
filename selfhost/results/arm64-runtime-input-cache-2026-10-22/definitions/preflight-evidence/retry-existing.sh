#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-runtime-input-cache
root=$main/.bench-work/worktrees/arm64-runtime-input-cache
[[ ! -e $base/EXISTING-DONE ]]
grep -Fxq 'darwin_arm64_runtime_cache_test: ok' "$base/darwin_arm64_runtime_cache.log"
mv "$base/darwin_arm64_runtime_pipeline_cache.log" "$base/pipeline-preflight.log"
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE
shasum -a 256 "$0" "$root/bench/darwin-arm64/performance/numeric_maps.meh" "$root/bench/darwin-arm64/performance/numeric_maps.expected" > "$base/retry-inputs.sha256"
if ! gtimeout -k 5 240 bash "$root/tests/toolchain/darwin_arm64_runtime_pipeline_cache_test.sh" "$base/mehc" "$root/stdlib" > "$base/darwin_arm64_runtime_pipeline_cache.log" 2>&1; then cat "$base/darwin_arm64_runtime_pipeline_cache.log"; exit 1; fi
shasum -a 256 -c "$base/existing-inputs.sha256" > "$base/existing-inputs-after"
shasum -a 256 -c "$base/retry-inputs.sha256" > "$base/retry-inputs-after"
touch "$base/EXISTING-DONE"
