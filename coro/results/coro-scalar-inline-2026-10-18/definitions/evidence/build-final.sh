#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-coro-scalar-inline-20261018
mkdir "$out/final"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-final"
for variant in baseline candidate; do
 compiler=/tmp/meh-correctness-global-isolation/sdk/bin/mehc
 if [[ $variant == candidate ]]; then compiler="$out/fixpoint/third"; fi
 mkdir "$out/final/$variant-bins"
 for workload in scalar_leaf spawnwarm fanout pingpong select numeric_leaf; do
  binary="$out/final/$variant-bins/$workload"
  if ! "$compiler" build "$root/bench/coro/meh/$workload.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log"; exit 1; fi
  echo "$variant $workload built"
 done
done
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
for workload in spawnwarm fanout pingpong select numeric_leaf; do
 baseline=$(selfhost_hash "$out/final/baseline-bins/$workload" "$out")
 candidate=$(selfhost_hash "$out/final/candidate-bins/$workload" "$out")
 printf '%s %s %s\n' "$workload" "$baseline" "$candidate" >> "$out/final/controls.sha256"
 [[ $baseline == "$candidate" ]]
done
shasum -a 256 "$out/final/"{baseline,candidate}-bins/{scalar_leaf,spawnwarm,fanout,pingpong,select,numeric_leaf} > "$out/final/programs.sha256"
echo 'all final controls are normalised byte-identical'
