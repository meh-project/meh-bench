#!/bin/bash
set -euo pipefail
out=/tmp/meh-inflate-tables-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
build() {
 name=$1; source=$2
 if ! "$compiler" build "$source" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/$name" > "$out/$name.build.log" 2>&1; then cat "$out/$name.build.log"; exit 1; fi
}
cp "$out/inflate-baseline.meh" "$out/stdlib/deflate/inflate.meh"
build coroutine-baseline "$out/coroutine/main.meh"
cp "$out/inflate-leaf-copy.meh" "$out/stdlib/deflate/inflate.meh"
build coroutine-leaf "$out/coroutine/main.meh"
build leaf-copy /Users/orb/src/meh/bench/gzip/compare/meh/decompress.meh
