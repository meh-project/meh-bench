#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-gzip-competition-20261018
compiler=/tmp/meh-gzip-overlap-flush-20261018/fixpoint/third
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
MEH_CACHE_DIR="$out/cache-meh" MEH_ARM64_PIPELINE=neon gtimeout -k 5 240 "$compiler" build "$root/bench/gzip/compare/meh/compress.meh" \
	--stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/meh" > "$out/meh.build.log" 2>&1
c++ -O2 -std=c++26 "$root/bench/gzip/compare/cpp/compress.cpp" -lz -o "$out/zlib" > "$out/zlib.build.log" 2>&1
GOCACHE="$out/cache-go" go -C "$root/bench/gzip/compare/go" build -o "$out/go" ./compress > "$out/go.build.log" 2>&1
go version > "$out/versions.txt"
c++ --version >> "$out/versions.txt"
"$compiler" version >> "$out/versions.txt"
sw_vers >> "$out/versions.txt"
git -C "$root" rev-parse HEAD > "$out/source-revision.txt"
shasum -a 256 "$compiler" "$out/meh" "$out/zlib" "$out/go" > "$out/programs.sha256"
shasum -a 256 "$root"/bench/gzip/compare/{meh/compress.meh,cpp/compress.cpp,go/compress/main.go} > "$out/fixtures.sha256"
rg --files "$root/mehc" "$root/stdlib" -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | xargs shasum -a 256 > "$out/sources.sha256"
