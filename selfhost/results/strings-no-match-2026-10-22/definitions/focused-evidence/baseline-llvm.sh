#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/strings-no-match
producer=$main/.bench-work/evidence/arm64-cache-assets/mehc
[[ -f $base/FOCUSED-DONE && ! -e $base/BASELINE-LLVM-DONE ]]
cmp "$main/stdlib/strings/search.meh" "$base/original-search.meh"
shasum -a 256 "$0" "$base/baseline.meh" "$producer" "$main/stdlib/strings/search.meh" > "$base/baseline-llvm-inputs.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp MEH_CACHE_DIR=$base/cache-baseline-llvm MEH_BACKEND=llvm
unset MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_MODULE_CACHE CXX
if ! gtimeout -k 5 180 "$producer" test "$base/baseline.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced > "$base/baseline-llvm.log" 2>&1; then cat "$base/baseline-llvm.log"; exit 1; fi
grep -Fxq 'ok testStrpkg (143 checks)' "$base/baseline-llvm.log"
shasum -a 256 -c "$base/baseline-llvm-inputs.sha256" > "$base/baseline-llvm-inputs-after"
touch "$base/BASELINE-LLVM-DONE"
