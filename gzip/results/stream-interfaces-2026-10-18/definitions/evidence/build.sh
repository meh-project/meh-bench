#!/bin/bash
set -euo pipefail
out=/tmp/meh-stream-audit-20261018
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=/tmp/meh-inflate-lookups-20261018/cache
compiler=/tmp/meh-auto-inline-20261018/hygienic/fixpoint/third
"$compiler" build "$out/main.meh" --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/audit"
"$compiler" build /Users/orb/src/meh/bench/gzip/compare/meh/gunzip_stream.meh --stdlib /Users/orb/src/meh/stdlib --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/meh"
export GOTOOLCHAIN=local GOCACHE="$out/go-cache" GOTELEMETRY=off
(cd /Users/orb/src/meh/bench/gzip/compare/go && /usr/local/go/bin/go build -o "$out/go" ./gunzip_stream)
/opt/homebrew/opt/llvm/bin/clang++ -O2 -std=c++26 /Users/orb/src/meh/bench/gzip/compare/cpp/gunzip_stream.cpp -lz -o "$out/zlib"
