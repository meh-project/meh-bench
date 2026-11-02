#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-words-20261018
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
repo=/Users/orb/src/meh
mkdir -p "$out/fixture"
cp "$repo/tests/gzip/guard.c" "$out/fixture/guard.c"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/check-cache"
for variant in shared packed combined; do
 ruby - "$out/tokens-$variant.meh" "$repo/tests/gzip/match_insert.meh" > "$out/fixture/main.meh" <<'RUBY'
s=File.read(ARGV[0])
%w[dfdeflateMatchHashShort dfdeflateMatchHashLong dfdeflateMatchInsert dfdeflateMatchInsertRange].each do |name|
 f=s[/^fn #{name}\(.*?^\}/m]; abort name unless f
 puts "@unsafe\n#{f}\n"
end
puts File.read(ARGV[1])
RUBY
 for backend in native llvm; do
  export MEH_BACKEND=''; if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
  if ! "$compiler" build "$out/fixture/main.meh" --stdlib "$repo/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/check-$variant-$backend" > "$out/check-$variant-$backend.build.log" 2>&1; then cat "$out/check-$variant-$backend.build.log"; exit 1; fi
  if ! MEH_LEAK=1 "$out/check-$variant-$backend" > "$out/check-$variant-$backend.log" 2>&1; then cat "$out/check-$variant-$backend.log"; exit 1; fi
  cat "$out/check-$variant-$backend.log"
 done
done
