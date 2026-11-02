#!/bin/bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-gzip-insert-range-20261018
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
"$compiler" build "$root/bench/gzip/compare/meh/compress.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/baseline" > "$out/baseline.build.log" 2>&1
# Repeat the exact public gzip API for long enough to sample normal codegen.
ruby - "$root/bench/gzip/compare/meh/compress.meh" "$out/profile.meh" <<'RUBY'
s=File.read(ARGV[0]).sub('out = gzip.Gzip(raw)', 'out:[]byte; for iteration = 0; iteration < 120; iteration += 1 { out = gzip.Gzip(raw) }')
File.write(ARGV[1],s)
RUBY
"$compiler" build "$out/profile.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/profile" > "$out/profile.build.log" 2>&1
