#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-string-result-accumulators
base=$main/.bench-work/evidence/arm64-string-result-accumulators
seed=$base/mehc
[[ -f $base/CANDIDATE-DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 150000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/build-cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES
shasum -a 256 "$seed" "$base/build-optimised.sh" > "$base/optimised-build-inputs.sha256"
cd "$root"
gtimeout -k 5 180 "$seed" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib --force -O2 --cpu generic --strip=never -o "$base/mehc-optimised" > "$base/optimised-build.log" 2>&1
"$base/mehc-optimised" check "$main/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$base/optimised-frontend.log" 2>&1
shasum -a 256 -c "$base/optimised-build-inputs.sha256" > "$base/optimised-build-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/optimised-build-sources-after"
shasum -a 256 "$base/mehc-optimised" > "$base/optimised-producer.sha256"
touch "$base/OPTIMISED-BUILD-DONE"
