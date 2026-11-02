#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-gzip-overlap-flush-20261018
compiler=/tmp/meh-clz-code-index-20261018/fixpoint/third
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_CACHE_DIR="$out/cache" MEH_ARM64_PIPELINE=neon
for variant in baseline overlap flush; do
	mkdir -p "$out/$variant"
	ruby "$out/variant.rb" "$variant"
	cp "$out/stdlib/gzip/match.meh" "$out/$variant/gzip-match.meh"
	cp "$out/stdlib/deflate/match.meh" "$out/$variant/deflate-match.meh"
	if ! gtimeout -k 5 180 "$compiler" build "$root/bench/gzip/compare/meh/compress.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/$variant/compress" > "$out/$variant/build.log" 2>&1; then
		cat "$out/$variant/build.log"; exit 1
	fi
	echo "$variant built"
done
shasum -a 256 "$compiler" "$out"/*/compress > "$out/binaries.sha256"
