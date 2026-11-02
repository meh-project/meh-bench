#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-cache-assets
seed=$root/.bench-work/evidence/arm64-fresh-concat/compiler-pairs/builders/baseline
[[ -f $base/BASELINE-DONE && ! -e $base/BUILT ]]
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 85000000 < 3000000000 ))
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp MEH_CACHE_DIR=$base/build-cache
(cd "$root"; git ls-files -z mehc stdlib scripts tests/toolchain/cache_transitive_test.sh | xargs -0 shasum -a 256) > "$base/fix-sources.sha256"
shasum -a 256 "$seed" "$0" > "$base/build-inputs.sha256"
gtimeout -k 5 180 "$seed" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib --force -O2 --cpu generic --strip=never -o "$base/mehc" > "$base/build.log" 2>&1
(cd "$root"; shasum -a 256 -c "$base/fix-sources.sha256") > "$base/build-sources-after"
shasum -a 256 -c "$base/build-inputs.sha256" > "$base/build-inputs-after"
shasum -a 256 "$base/mehc" > "$base/producer.sha256"
touch "$base/BUILT"
