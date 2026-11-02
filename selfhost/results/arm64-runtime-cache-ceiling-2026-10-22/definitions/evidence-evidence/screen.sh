#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-runtime-cache-ceiling
[[ -f $base/BUILT && ! -e $base/screen ]]
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 140000000 < 3000000000 ))
unset MEH_RUNTIME_CACHE_CEILING MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE MEH_LEAK MEH_CORO_STATS MEH_LLVM_PREFIX CXX
export MEHPROCS=1 MEH_LLVM_SHARDS=1 TMPDIR=$base/tmp
shasum -a 256 "$base/screen.sh" "$base/compare-ceiling.sh" "$root/bench/selfhost/compare-builders.sh" "$base/mehc" > "$base/screen-inputs.sha256"
bash "$base/compare-ceiling.sh" "$base/mehc" "$base/mehc" "$base/screen" 3 neon identical
shasum -a 256 -c "$base/screen-inputs.sha256" > "$base/screen-inputs-after"
touch "$base/SCREEN-DONE"
