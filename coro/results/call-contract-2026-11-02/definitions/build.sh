#!/usr/bin/env bash
set -euo pipefail
root=$(pwd)
work="$root/.bench-work/coro-call-contract"
stdlib="$work/source/stdlib"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_ARM64_PIPELINE MEH_ARM64_CORO_ARGS
mkdir -p "$work/bin" "$work/logs"
for variant in control candidate llvm; do
 compiler="$root/.bench-work/coro-native-recovery/cfg-all-fixpoint/third"; backend=
 if [[ $variant == candidate ]]; then compiler="$work/fixpoint/third"; fi
 if [[ $variant == llvm ]]; then backend=llvm; compiler="$work/fixpoint/third"; fi
 for name in pingpong select fanout spawnlocal; do
  command=(env MEH_BACKEND="$backend" MEH_CACHE_DIR="$work/cache-$variant" gtimeout -k 5 600 "$compiler" build "$root/bench/coro/meh/$name.meh" --stdlib "$stdlib" --static-runtime --static-stdlib -Obalanced --strip never --force -v -o "$work/bin/$variant-$name")
  printf '%q ' "${command[@]}" >> "$work/commands.sh"; printf '\n' >> "$work/commands.sh"
  if ! "${command[@]}" > "$work/logs/build-$variant-$name.log" 2>&1; then cat "$work/logs/build-$variant-$name.log"; exit 1; fi
  echo "built $variant $name"
 done
done
shasum -a 256 "$work"/bin/* > "$work/binaries.sha256"
find "$work"/cache-* -type f \( -name '*.o' -o -name '*.a' \) -exec shasum -a 256 {} + > "$work/providers.sha256"
