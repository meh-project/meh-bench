#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-match-word-tail-20261018
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS MEH_MEMORY_STATS
export MEH_CACHE_DIR="$out/cache-checkout"
for backend in native llvm; do
 export MEH_BACKEND=''; if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
 for suite in gzip_differential gzip_tar; do
  if ! bash "$root/tests/gzip/${suite}_test.sh" "$out/compiler" > "$out/$suite-$backend.log" 2>&1; then cat "$out/$suite-$backend.log"; exit 1; fi
  echo "$suite $backend passed"
 done
done
