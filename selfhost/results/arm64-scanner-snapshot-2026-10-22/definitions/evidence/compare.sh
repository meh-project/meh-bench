#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-scanner-snapshot
baseline=$main/.bench-work/evidence/arm64-declared-names/mehc
candidate=$base/mehc
[[ -f $base/BUILD-DONE && -f $base/CHECK-DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 150000000 < 3000000000 )) || exit 1
shasum -a 256 "$base/compare.sh" "$base/compare-builders.sh" "$baseline" "$candidate" > "$base/compare-inputs.sha256"
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT CXX MEH_LLVM_PREFIX
bash "$base/compare-builders.sh" "$baseline" "$candidate" "$base/compiler-pairs" 3 neon identical > "$base/compare.log" 2>&1
shasum -a 256 -c "$base/compare-inputs.sha256" > "$base/compare-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/compare-experiment-sources-after"
touch "$base/COMPARE-DONE"
