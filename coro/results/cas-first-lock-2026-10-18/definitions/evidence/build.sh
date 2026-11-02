#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-lock-cas-first-20261018
compiler=/tmp/meh-correctness-global-isolation/sdk/bin/mehc
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS MEH_MEMORY_STATS
export MEH_ARM64_PIPELINE=neon
export MEH_CACHE_DIR="$out/cache"
for variant in baseline candidate; do
 if [[ $variant == candidate ]]; then
  perl -0777 -i -pe 's/\t\tfor rawAtomicLoad32\(lock\) != 0 \{ rawCpuRelax\(\) \}\n//; s/\t\trawCpuRelax\(\)\n/\t\trawCpuRelax()\n\t\tfor rawAtomicLoad32(lock) != 0 { rawCpuRelax() }\n/' "$out/stdlib/runtime/coro_lock.meh"
  cp "$out/stdlib/runtime/coro_lock.meh" "$out/candidate-lock.meh"
 fi
 for workload in spawnwarm fanout pingpong select numeric_leaf; do
  binary="$out/$variant/$workload"
  if ! "$compiler" build "$root/bench/coro/meh/$workload.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then
   cat "$binary.build.log"; exit 1
  fi
  echo "$variant $workload built"
 done
done
shasum -a 256 "$compiler" "$out"/{baseline,candidate}/{spawnwarm,fanout,pingpong,select,numeric_leaf} > "$out/binaries.sha256"
