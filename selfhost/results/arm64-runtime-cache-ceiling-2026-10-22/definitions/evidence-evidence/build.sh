#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=$root/.bench-work/evidence/arm64-runtime-cache-ceiling
source=$root/.bench-work/worktrees/arm64-runtime-cache-ceiling
seed=$root/.bench-work/evidence/arm64-fresh-concat/compiler-pairs/builders/baseline
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 100000000 < 3000000000 ))
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$out/tmp MEH_CACHE_DIR=$out/build-cache
(cd "$source"; git ls-files -z mehc stdlib scripts | xargs -0 shasum -a 256) > "$out/producer-sources.sha256"
shasum -a 256 "$seed" "$out/build.sh" > "$out/build-inputs.sha256"
gtimeout -k 5 180 "$seed" build "$source/mehc" --stdlib "$source/stdlib" --static-runtime --static-stdlib --force -O2 --cpu generic --strip=never -o "$out/mehc" > "$out/build.log" 2>&1
"$out/mehc" check "$root/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$source/stdlib" > "$out/frontend.log" 2>&1
(cd "$source"; shasum -a 256 -c "$out/producer-sources.sha256") > "$out/producer-sources-after"
shasum -a 256 -c "$out/build-inputs.sha256" > "$out/build-inputs-after"
shasum -a 256 "$out/mehc" > "$out/producer.sha256"
touch "$out/BUILT"
