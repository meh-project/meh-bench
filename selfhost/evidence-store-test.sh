#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/meh-evidence-store.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export MEH_BENCH_ROOT=$tmp/project MEH_EVIDENCE_STORE=$tmp/store
report=$MEH_BENCH_ROOT/selfhost/results/example
mkdir -p "$report"
printf 'reproducible evidence\n' > "$tmp/payload"
tar -czf "$report/evidence.tar.gz" -C "$tmp" payload
original=$(shasum -a 256 "$report/evidence.tar.gz" | awk '{print $1}')
mkdir -p "$MEH_BENCH_ROOT/darwin-arm64/performance/results/example" "$MEH_BENCH_ROOT/tests/tool/plugin-fixture"
cp "$report/evidence.tar.gz" "$MEH_BENCH_ROOT/darwin-arm64/performance/results/example/evidence.tar.gz"
cp "$report/evidence.tar.gz" "$MEH_BENCH_ROOT/tests/tool/plugin-fixture/fixture.tgz"
ruby "$root/selfhost/evidence-store.rb" collect
for section in selfhost darwin-arm64/performance; do
	archive=$MEH_BENCH_ROOT/$section/results/example/evidence.tar.gz
	[[ -L $archive ]]
	[[ $(shasum -a 256 "$archive" | awk '{print $1}') == "$original" ]]
done
[[ ! -L $MEH_BENCH_ROOT/tests/tool/plugin-fixture/fixture.tgz ]]
ruby "$root/selfhost/evidence-store.rb" collect
for section in selfhost darwin-arm64/performance; do rm "$MEH_BENCH_ROOT/$section/results/example/evidence.tar.gz"; done
ruby "$root/selfhost/evidence-store.rb" restore
ruby "$root/selfhost/evidence-store.rb" verify
# A conflicting store must fail without replacing the original source archive.
rm "$report/evidence.tar.gz"
cp "$MEH_EVIDENCE_STORE/bench/selfhost/results/example/evidence.tar.gz" "$report/evidence.tar.gz"
printf 'corrupt\n' > "$MEH_EVIDENCE_STORE/bench/selfhost/results/example/evidence.tar.gz"
if ruby "$root/selfhost/evidence-store.rb" collect > "$tmp/conflict.log" 2>&1; then exit 1; fi
rg -q 'archive identity mismatch' "$tmp/conflict.log"
[[ ! -L $report/evidence.tar.gz ]]
[[ $(shasum -a 256 "$report/evidence.tar.gz" | awk '{print $1}') == "$original" ]]
# Reject path traversal before accessing any archive outside the store.
printf 'path\tbytes\tsha256\nbench/selfhost/results/../../escape.tar.gz\t0\t%s\n' "$original" > "$MEH_BENCH_ROOT/selfhost/results/raw-archives.tsv"
if ruby "$root/selfhost/evidence-store.rb" verify > "$tmp/path.log" 2>&1; then exit 1; fi
rg -q 'unsafe archive path' "$tmp/path.log"
printf 'evidence store: relocation, repeat collection, restoration, integrity failure and traversal checks pass\n'
