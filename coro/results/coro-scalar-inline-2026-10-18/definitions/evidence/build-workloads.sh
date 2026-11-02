#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-coro-scalar-inline-20261018
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-workloads"
for variant in baseline candidate; do
 compiler=/tmp/meh-correctness-global-isolation/sdk/bin/mehc
 if [[ $variant == candidate ]]; then compiler="$out/candidate"; fi
 mkdir -p "$out/$variant-bins"
 for workload in scalar_leaf spawnwarm fanout pingpong select numeric_leaf; do
  source="$root/bench/coro/meh/$workload.meh"
  if [[ $workload == scalar_leaf ]]; then source="$out/scalar_leaf.meh"; fi
  binary="$out/$variant-bins/$workload"
  if ! "$compiler" build "$source" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log"; exit 1; fi
  echo "$variant $workload built"
 done
done
