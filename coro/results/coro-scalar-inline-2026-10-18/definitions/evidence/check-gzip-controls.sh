#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-coro-scalar-inline-20261018
mkdir "$out/gzip-controls"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-final"
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
for name in compress decompress gunzip_stream; do
 for variant in baseline candidate; do
  compiler=/tmp/meh-correctness-global-isolation/sdk/bin/mehc
  if [[ $variant == candidate ]]; then compiler="$out/fixpoint/third"; fi
  if ! "$compiler" build "$root/bench/gzip/compare/meh/$name.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/gzip-controls/$variant-$name" > "$out/gzip-controls/$variant-$name.build.log" 2>&1; then cat "$out/gzip-controls/$variant-$name.build.log"; exit 1; fi
 done
 b=$(selfhost_hash "$out/gzip-controls/baseline-$name" "$out")
 c=$(selfhost_hash "$out/gzip-controls/candidate-$name" "$out")
 printf '%s %s %s\n' "$name" "$b" "$c" >> "$out/gzip-controls/normalised.sha256"
 [[ $b == "$c" ]]
 echo "$name normalised binary matches"
done
