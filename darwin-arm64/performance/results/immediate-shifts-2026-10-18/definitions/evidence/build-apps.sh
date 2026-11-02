#!/bin/bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-arm64-shifts-20261018
mkdir -p "$out/coroutines"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon
for variant in baseline candidate; do
 compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
 if [[ $variant == candidate ]]; then compiler="$out/third"; fi
 export MEH_CACHE_DIR="$out/app-cache-$variant"
 if [[ $variant == candidate ]]; then
  if ! "$compiler" build "$root/bench/gzip/compare/meh/compress.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/candidate" > "$out/candidate.build.log" 2>&1; then cat "$out/candidate.build.log"; exit 1; fi
 fi
 for name in scalar_leaf spawnwarm pingpong; do
  if ! "$compiler" build "$root/bench/coro/meh/$name.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/coroutines/$name-$variant" > "$out/coroutines/$name-$variant.build.log" 2>&1; then cat "$out/coroutines/$name-$variant.build.log"; exit 1; fi
 done
done
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
printf 'fixture\tbaseline_normalised_sha256\tcandidate_normalised_sha256\n' > "$out/coroutines/identities.tsv"
for name in scalar_leaf spawnwarm pingpong; do
 left=$(selfhost_hash "$out/coroutines/$name-baseline" "$out")
 right=$(selfhost_hash "$out/coroutines/$name-candidate" "$out")
 printf '%s\t%s\t%s\n' "$name" "$left" "$right" >> "$out/coroutines/identities.tsv"
done
