#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-fresh-concat
base=$main/.bench-work/evidence/arm64-fresh-concat
stage=$1
seed=$main/.bench-work/evidence/arm64-string-result-accumulators/selfhost/stages/third
if [[ $stage == optimised ]]; then seed=$base/mehc; [[ -f $base/candidate-CHECK-DONE ]] || exit 1
elif [[ $stage == first ]]; then [[ -f $base/baseline-CHECK-DONE ]] || exit 1
else exit 1; fi
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 85000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/build-cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT CXX MEH_LLVM_PREFIX
producer=$base/mehc
[[ $stage != optimised ]] || producer=$base/mehc-optimised
shasum -a 256 "$seed" "$base/build.sh" > "$base/$stage-build-inputs.sha256"
cd "$root"
gtimeout -k 5 180 "$seed" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib --force -O2 --cpu generic --strip=never -o "$producer" > "$base/$stage-build.log" 2>&1
"$producer" check "$main/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$base/$stage-frontend.log" 2>&1
shasum -a 256 -c "$base/$stage-build-inputs.sha256" > "$base/$stage-build-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/$stage-build-sources-after"
shasum -a 256 "$producer" > "$base/$stage-producer.sha256"
touch "$base/$stage-BUILD-DONE"
