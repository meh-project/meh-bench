#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=$root/.bench-work/evidence/arm64-frame-exits/baseline
mkdir -p "$out/tmp"
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 200000000 < 3000000000 )) || exit 1
cd "$root"
git rev-parse HEAD > "$out/revision"
git ls-files -z mehc stdlib scripts | xargs -0 shasum -a 256 > "$out/sources.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache TMPDIR=$out/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
seed=$root/.bench-work/evidence/ennui-mutable-global/compiler/third
shasum -a 256 "$seed" "$root/.bench-work/evidence/arm64-frame-exits/baseline.sh" > "$out/inputs.sha256"
gtimeout -k 5 180 "$seed" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib --force -O2 --cpu generic --strip=never -o "$out/mehc" > "$out/build.log" 2>&1
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
shasum -a 256 -c "$out/sources.sha256" > "$out/sources-after"
shasum -a 256 "$out/mehc" > "$out/producer.sha256"
touch "$out/DONE"
