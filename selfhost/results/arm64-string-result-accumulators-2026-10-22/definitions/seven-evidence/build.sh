#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-string-result-accumulators
base=$main/.bench-work/evidence/arm64-string-result-accumulators
seed=$main/.bench-work/evidence/arm64-declared-names/selfhost/stages/third
[[ -f $base/CONTROLS-DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 150000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/build-cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES
shasum -a 256 "$seed" "$base/build.sh" > "$base/build-inputs.sha256"
cd "$root"
gtimeout -k 5 180 "$seed" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib --force -O2 --cpu generic --strip=never -o "$base/mehc" > "$base/build.log" 2>&1
"$base/mehc" check "$main/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$base/frontend.log" 2>&1
shasum -a 256 -c "$base/build-inputs.sha256" > "$base/build-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/build-sources-after"
shasum -a 256 "$base/mehc" > "$base/producer.sha256"
touch "$base/BUILD-DONE"
