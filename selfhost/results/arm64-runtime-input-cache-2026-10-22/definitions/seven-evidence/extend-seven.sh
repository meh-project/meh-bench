#!/usr/bin/env bash
set -euo pipefail
ROOT=/Users/orb/src/meh
base=$ROOT/.bench-work/evidence/arm64-runtime-input-cache
out=$base/compiler-pairs
[[ -f $base/SCREEN-DONE && -f $out/DONE && ! -e $base/SEVEN-DONE && ! -e $out/cache ]]
(( $(du -sk "$ROOT/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 ))
cd "$ROOT"
shasum -a 256 -c "$out/builders.sha256" > "$base/seven-builders-before"
shasum -a 256 -c "$out/sources.sha256" > "$base/seven-sources-before"
cp "$out/samples.tsv" "$base/screen-samples-prefix.tsv"
cp "$out/normalised-hashes.tsv" "$base/screen-hashes-prefix.tsv"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache TMPDIR=$base/tmp
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE CXX
SELFHOST_SCRIPTS_DIR=$ROOT/scripts
source "$ROOT/scripts/selfhost-lib.sh"
source "$base/build-function.sh"
ar_tool=$(cat "$out/archive-tool")
output_policy=identical
shasum -a 256 "$0" "$base/build-function.sh" "$ROOT/bench/selfhost/compare-builders.sh" > "$base/seven-inputs.sha256"
for ((sample=4; sample<=7; sample++)); do
 order=(baseline candidate)
 if ((sample%2==0)); then order=(candidate baseline); fi
 for variant in "${order[@]}"; do
  build warm "$sample" "$variant"
  grep -Fq 'libmeh_runtime.a: up to date (cached)' "$out/warm-$sample-$variant.log"
 done
done
ruby - "$base" "$out" <<'RUBY'
b,o=ARGV
[['screen-samples-prefix.tsv','samples.tsv'],['screen-hashes-prefix.tsv','normalised-hashes.tsv']].each{|a,z|raise 'old cohort changed' unless File.binread(o+'/'+z).start_with?(File.binread(b+'/'+a))}
RUBY
shasum -a 256 -c "$out/builders.sha256" > "$base/seven-builders-after"
shasum -a 256 -c "$out/sources.sha256" > "$base/seven-sources-after"
shasum -a 256 -c "$out/tools.sha256" > "$base/seven-tools-after"
shasum -a 256 -c "$base/seven-inputs.sha256" > "$base/seven-inputs-after"
touch "$base/SEVEN-DONE"
