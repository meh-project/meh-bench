#!/usr/bin/env bash
set -euo pipefail
ROOT=/Users/orb/src/meh
base=$ROOT/.bench-work/evidence/arm64-runtime-input-cache
out=$base/cold-pairs
[[ -f $base/SEVEN-DONE && -f $base/cold-profile/DONE && ! -e $out ]]
(( $(du -sk "$ROOT/.bench-work" | awk '{print $1}') * 1024 + 140000000 < 3000000000 ))
mkdir -p "$out/builders" "$out/outputs"
cp "$base/compiler-pairs/builders/baseline" "$out/builders/baseline"
cp "$base/compiler-pairs/builders/candidate" "$out/builders/candidate"
cd "$ROOT"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache TMPDIR=$base/tmp
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE CXX
SELFHOST_SCRIPTS_DIR=$ROOT/scripts
source "$ROOT/scripts/selfhost-lib.sh"
source "$base/cold-build-function.sh"
ar_tool=$(cat "$base/compiler-pairs/archive-tool")
output_policy=identical
shasum -a 256 "$0" "$base/cold-build-function.sh" "$base/archive-cold-cell.rb" "$ROOT/bench/selfhost/compare-builders.sh" "$ROOT/scripts/selfhost-lib.sh" "$ROOT/scripts/runtime-object-hashes.sh" "$ROOT/scripts/normalise-macho.pl" "$ROOT/scripts/normalise-runtime-object.pl" > "$out/tools.sha256"
shasum -a 256 "$out/builders/baseline" "$out/builders/candidate" > "$out/builders.sha256"
cp "$base/compiler-pairs/sources.sha256" "$out/sources.sha256"
git rev-parse HEAD > "$out/revision"
cp "$base/compiler-pairs/host" "$out/host"
printf 'Compiler artefact cache recreated for every role/run at the same pathname; OS caches not flushed. One worker/shard; generic/neon balanced full-static compilation.\n' > "$out/policy"
printf 'state\tsample\tbuilder\twall_s\tuser_s\tsystem_s\tpeak_rss_bytes\texecutable_bytes\n' > "$out/samples.tsv"
printf 'state\tsample\tbuilder\tnormalised_sha256\n' > "$out/normalised-hashes.tsv"
for ((sample=1; sample<=15; sample++)); do
 (( $(du -sk "$ROOT/.bench-work" | awk '{print $1}') * 1024 + 140000000 < 3000000000 ))
 [[ ! -e $out/cache && ! -e $out/cache-baseline && ! -e $out/cache-candidate ]]
 order=(baseline candidate)
 if ((sample%2==0)); then order=(candidate baseline); fi
 for variant in "${order[@]}"; do
  build cold "$sample" "$variant"
  grep -Fq 'libmeh_runtime.a: generating LLVM IR' "$out/cold-$sample-$variant.log"
  if ((sample>1)); then cmp "$out/cold-1-$variant.runtime-sha256" "$out/cold-$sample-$variant.runtime-sha256"; fi
 done
 shasum -a 256 -c "$out/sources.sha256" > "$out/pair-$sample-sources-after"
 shasum -a 256 -c "$out/builders.sha256" > "$out/pair-$sample-builders-after"
 awk -v n="$sample" 'BEGIN{FS=OFS="\t"} NR==1 || $2==n' "$out/samples.tsv" > "$out/pair-$sample.tsv"
 ruby "$base/archive-cold-cell.rb" "$sample" > "$out/pair-$sample-archive.log" 2>&1
 touch "$out/PAIR-$sample-DONE"
done
shasum -a 256 -c "$out/tools.sha256" > "$out/tools-after"
shasum -a 256 -c "$out/builders.sha256" > "$out/builders-after"
shasum -a 256 -c "$out/sources.sha256" > "$out/sources-after"
touch "$out/DONE"
