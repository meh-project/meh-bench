#!/bin/bash
set -euo pipefail
out=/tmp/meh-inflate-tables-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
export MEH_LLVM_PREFIX=/opt/homebrew/opt/llvm
for backend in native llvm; do
 if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
 for suite in codec-core gzip_tar_test; do
  log="$out/final-$backend-$suite.log"
  script="tests/gzip/$suite.sh"; if [[ $suite == codec-core ]]; then script="$out/codec-core.sh"; fi
  if ! bash "$script" "$out/wrapper" > "$log" 2>&1; then cat "$log"; exit 1; fi
  tail -4 "$log"
 done
done
if ! bash tests/gzip/inflate_copy_test.sh "$out/wrapper" > "$out/final-guarded.log" 2>&1; then cat "$out/final-guarded.log"; exit 1; fi
cat "$out/final-guarded.log"
