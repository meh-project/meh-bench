#!/bin/bash
set -euo pipefail
out=/tmp/meh-inflate-lookups-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
export MEH_LLVM_PREFIX=/opt/homebrew/opt/llvm
for backend in native llvm; do
 if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
 for suite in gzip_differential_test gzip_tar_test; do
  log="$out/$backend-$suite.log"
  if ! bash "tests/gzip/$suite.sh" "$out/wrapper" > "$log" 2>&1; then cat "$log"; exit 1; fi
  tail -4 "$log"
 done
done
