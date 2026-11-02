#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/strings-no-match
base=$main/.bench-work/evidence/strings-no-match
seed=$main/.bench-work/evidence/arm64-cache-assets/selfhost/stages/third
[[ -f $base/FOCUSED-DONE && ! -e $base/BUILT ]]
[[ $(shasum -a 256 "$seed" | cut -d ' ' -f 1) == ef32c5c2cd07d1d514b5d5325d131c5d9b545a48b15628a485734389b88bad2d ]]
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 85000000 < 3000000000 ))
export TMPDIR=$base/tmp MEH_CACHE_DIR=$base/build-cache MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE CXX
(cd "$root"; rg --files mehc stdlib scripts | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$base/build-sources.sha256"
shasum -a 256 "$0" "$seed" > "$base/build-inputs.sha256"
if ! gtimeout -k 5 180 "$seed" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib -O2 --cpu generic --strip=never --force -o "$base/mehc" > "$base/build.log" 2>&1; then cat "$base/build.log"; exit 1; fi
(cd "$root"; shasum -a 256 -c "$base/build-sources.sha256") > "$base/build-sources-after"
shasum -a 256 -c "$base/build-inputs.sha256" > "$base/build-inputs-after"
shasum -a 256 "$base/mehc" > "$base/candidate-producer.sha256"
touch "$base/BUILT"
