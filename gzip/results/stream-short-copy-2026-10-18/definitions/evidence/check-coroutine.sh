#!/bin/bash
set -euo pipefail
out=/tmp/meh-stream-short-copy-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
build() {
 if ! "$compiler" build "$@" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force > "$out/coroutine-check-current.log" 2>&1; then cat "$out/coroutine-check-current.log"; exit 1; fi
 cat "$out/coroutine-check-current.log" >> "$out/coroutine-check-build.log"
}
build "$out/coroutine-model.meh" -o "$out/coroutine-model"
if ! MEH_LEAK=1 MEHPROCS=1 "$out/coroutine-model" > "$out/coroutine-model.stdout" 2> "$out/coroutine-model.stderr"; then cat "$out/coroutine-model.stdout" "$out/coroutine-model.stderr"; exit 1; fi
printf 'stream copy metadata: 4560 match and 196 stored coroutine cases passed\n' | cmp - "$out/coroutine-model.stdout"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' | cmp - "$out/coroutine-model.stderr"
build "$out/exact-coroutine.meh" -o "$out/exact-coroutine"
ruby "$out/check-all.rb" > "$out/exact-coroutine.log"
