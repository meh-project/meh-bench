#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/strings-no-match
producer=$main/.bench-work/evidence/arm64-cache-assets/mehc
[[ -f $base/SCREEN-DONE && ! -e $base/micro ]]
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 90000000 < 3000000000 ))
ruby "$base/prepare-micro.rb"
shasum -a 256 "$0" "$base/prepare-micro.rb" "$producer" "$base/micro/fixture/main.meh" "$base/micro/cases.json" > "$base/micro/build-inputs.sha256"
export TMPDIR=$base/tmp MEH_CACHE_DIR=$base/micro/build-cache MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_LEAK CXX
if ! gtimeout -k 5 180 "$producer" build "$base/micro/fixture/main.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --strip=never --force -o "$base/micro/program" > "$base/micro/build.log" 2>&1; then cat "$base/micro/build.log"; exit 1; fi
shasum -a 256 -c "$base/micro/build-inputs.sha256" > "$base/micro/build-inputs-after"
shasum -a 256 "$base/micro/program" > "$base/micro/program.sha256"
touch "$base/micro/BUILT"
