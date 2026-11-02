#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261019
work=$base/arm64-function-instructions-v3
prepared=$work/preparation
[[ -f $prepared/PREPARED && ! -e $work/seven-pairs ]]
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
cd "$root"
shasum -a 256 -c "$prepared/main-after.sha256" > "$work/main-before-measurement-check"
shasum -a 256 -c "$prepared/tree-after.sha256" > "$work/tree-before-measurement-check"
shasum -a 256 -c "$prepared/builders.sha256" > "$work/builders-before-measurement-check"
pmset -g batt > "$work/power-before-measurement.txt"
shasum -a 256 -c "$work/actual-tools.sha256" > "$work/actual-tools-before-measurement-check"
shasum -a 256 "$0" > "$work/measurement-driver.sha256"
printf 'serial complete direct compiler builds; seven alternating warm pairs after separate initial per-builder observations; generic default CPU, balanced, neon, full static runtime and stdlib; tracing disabled; exact output identity required after UUID/signature normalisation; fixed active cache pathname with separate per-builder contents; filesystem caches not flushed; no other builds/tests/benchmarks during measurement\n' > "$work/measurement-policy"
bash "$root/bench/selfhost/compare-builders.sh" "$prepared/bin/predecessor" "$prepared/bin/mehc" "$work/seven-pairs" 7 neon identical
ruby "$base/summarise-pairs.rb" compiler "$work/seven-pairs/samples.tsv" 7 > "$work/paired-summary.tsv"
shasum -a 256 -c "$prepared/main-after.sha256" > "$work/main-after-measurement-check"
shasum -a 256 -c "$prepared/tree-after.sha256" > "$work/tree-after-measurement-check"
shasum -a 256 -c "$work/actual-tools.sha256" > "$work/actual-tools-after-measurement-check"
shasum -a 256 -c "$work/measurement-driver.sha256" > "$work/measurement-driver-check"
printf 'seven-pair output/identity guards passed; review confidence intervals, RSS and sizes before broader correctness gate or promotion\n' > "$work/MEASURED"
