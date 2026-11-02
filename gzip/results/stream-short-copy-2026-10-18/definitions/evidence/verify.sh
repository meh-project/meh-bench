#!/bin/bash
set -euo pipefail
out=/tmp/meh-stream-short-copy-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
export MEH_LLVM_PREFIX=/opt/homebrew/opt/llvm
if ! bash tests/gzip/stream_short_copy_test.sh "$out/wrapper" > "$out/guarded-short.log" 2>&1; then cat "$out/guarded-short.log"; exit 1; fi
cat "$out/guarded-short.log"
for backend in native llvm; do
 if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
 for suite in codec-core gzip_tar_test; do
  log="$out/$backend-$suite.log"
  script="tests/gzip/$suite.sh"; if [[ $suite == codec-core ]]; then script="$out/codec-core.sh"; fi
  if ! bash "$script" "$out/wrapper" > "$log" 2>&1; then cat "$log"; exit 1; fi
  tail -4 "$log"
 done
done
