#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Build the existing comparison workloads once, before corpus measurements.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
DEST="${1:?usage: build.sh <binary-directory>}"
mkdir -p "$DEST"
DEST="$(cd "$DEST" && pwd)"
export GOCACHE="${GOCACHE:-$DEST/go-cache}"
MEHC="${MEHC:-mehc}"
GO_BIN="${GO_BIN:-go}"
CXX_BIN="${CXX:-c++}"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
bench_report_compiler meh "$MEHC"
for op in compress decompress gunzip_stream; do
	"$MEHC" build "$DIR/../compare/meh/$op.meh" --stdlib "$ROOT/stdlib" "--opt=${OPT:-balanced}" --force -o "$DEST/${op}_meh"
	"$CXX_BIN" -O2 -std=c++26 "$DIR/../compare/cpp/$op.cpp" -lz -o "$DEST/${op}_cpp"
	( cd "$DIR/../compare/go" && "$GO_BIN" build -o "$DEST/${op}_go" "./$op" )
done
"$GO_BIN" build -o "$DEST/corpus-compare" "$DIR/compare/main.go"
