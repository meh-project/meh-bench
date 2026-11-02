#!/bin/bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-gzip-insert-range-20261018
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/verification-cache"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
for backend in native llvm; do
 export MEH_BACKEND=''
 if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
 if ! bash "$root/tests/gzip/gzip_differential_test.sh" /tmp/meh-auto-inline-20261018/hygienic/wrapper-third > "$out/differential-$backend.log" 2>&1; then cat "$out/differential-$backend.log"; exit 1; fi
 echo "$backend differential passed"
done
unset MEH_BACKEND
if ! bash "$root/tests/gzip/gzip_tar_test.sh" /tmp/meh-auto-inline-20261018/hygienic/wrapper-third > "$out/gzip-tar.log" 2>&1; then cat "$out/gzip-tar.log"; exit 1; fi
echo 'streaming/tar passed'
