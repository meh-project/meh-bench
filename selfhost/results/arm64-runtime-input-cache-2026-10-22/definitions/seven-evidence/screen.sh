#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-runtime-input-cache
root=$main/.bench-work/worktrees/arm64-runtime-input-cache
baseline=$main/.bench-work/evidence/arm64-cache-assets/mehc
[[ -f $base/EXISTING-DONE && -f $base/validation/UNSUPPORTED-DONE && ! -e $base/compiler-pairs ]]
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 140000000 < 3000000000 ))
(cd "$root"; shasum -a 256 -c "$base/sources.sha256") > "$base/pre-screen-sources-after"
shasum -a 256 "$0" "$main/bench/selfhost/compare-builders.sh" "$baseline" "$base/mehc" > "$base/screen-inputs.sha256"
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1
unset MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE MEH_LEAK MEH_CORO_STATS MEH_LLVM_PREFIX CXX
bash "$main/bench/selfhost/compare-builders.sh" "$baseline" "$base/mehc" "$base/compiler-pairs" 3 neon identical
shasum -a 256 -c "$base/screen-inputs.sha256" > "$base/screen-inputs-after"
touch "$base/SCREEN-DONE"
