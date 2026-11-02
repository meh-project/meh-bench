#!/bin/bash
set -euo pipefail
out=/tmp/meh-inflate-tables-20261018
export GOTOOLCHAIN=local GOCACHE="$out/go-cache" GOTELEMETRY=off
unset GOFLAGS GODEBUG GOEXPERIMENT GOGC GOMEMLIMIT
(cd /Users/orb/src/meh/bench/gzip/compare/go && /usr/local/go/bin/go build -o "$out/comparison/go" ./decompress)
/opt/homebrew/opt/llvm/bin/clang++ -O2 -std=c++26 "$out/comparison/decompress.cpp" -lz -o "$out/comparison/zlib"
/opt/homebrew/opt/llvm/bin/clang++ -O2 "$out/comparison/zlib-version.cpp" -lz -o "$out/comparison/version"
{ /usr/local/go/bin/go version; /opt/homebrew/opt/llvm/bin/clang++ --version; "$out/comparison/version"; sw_vers; uname -m; } > "$out/comparison/versions.txt"
shasum -a 256 "$out/comparison/decompress.go" "$out/comparison/decompress.cpp" /Users/orb/src/meh/bench/gzip/compare/go/go.mod /usr/local/go/src/compress/flate/*.go /usr/local/go/src/compress/gzip/*.go > "$out/comparison/sources.sha256"
