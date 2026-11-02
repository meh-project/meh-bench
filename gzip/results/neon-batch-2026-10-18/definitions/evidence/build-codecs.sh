#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon-batch-20261018
repo=/Users/orb/src/meh
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/codec-cache"
cp -R "$repo/stdlib" "$out/stdlib"
cp "$repo/stdlib/deflate/match.meh" "$out/match-baseline.meh"
build() {
 if ! /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build "$repo/bench/gzip/compare/meh/compress.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/$1" > "$out/$1.build.log" 2>&1; then cat "$out/$1.build.log"; exit 1; fi
}
build baseline
for variant in c64 prefix8 prefix16; do
 ruby "$out/switch-codec.rb" "$variant"
 export MEH_CACHE_DIR="$out/codec-cache-$variant"
 build "$variant"
 echo "$variant built"
done
