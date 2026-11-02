#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon-batch-20261018
cmp "$out/codec-prefix16.c" "$out/stdlib/deflate/match_probe.c"
restore() { cp "$out/codec-prefix16.c" "$out/stdlib/deflate/match_probe.c"; }
trap restore EXIT HUP INT TERM
cp "$out/codec-profile.c" "$out/stdlib/deflate/match_probe.c"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/profile-cache"
if ! /tmp/meh-auto-inline-20261018/hygienic/fixpoint/third build "$out/profile-fixture/main.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/profile" > "$out/profile.build.log" 2>&1; then cat "$out/profile.build.log"; exit 1; fi
