#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261019/llvm-job-limit
built=$work/build-formatted
out=$work/compiler-pairs
[[ -f $work/validation/VALIDATED && ! -e $out ]]
cd "$root"
shasum -a 256 -c "$built/main-after.sha256" > "$work/main-before-compiler-pairs-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$work/tree-before-compiler-pairs-check"
shasum -a 256 -c "$built/builders.sha256" > "$work/builders-before-compiler-pairs-check"
shasum -a 256 "$0" /tmp/meh-arm64-resume-20261019/summarise-pairs.rb > "$work/compiler-pairs-driver.sha256"
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_BACKEND MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
bash "$root/bench/selfhost/compare-builders.sh" "$built/bin/predecessor" "$built/bin/candidate" "$out" 7 neon identical
shasum -a 256 -c "$built/main-after.sha256" > "$work/main-after-compiler-pairs-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$work/tree-after-compiler-pairs-check"
shasum -a 256 -c "$built/builders.sha256" > "$work/builders-after-compiler-pairs-check"
ruby /tmp/meh-arm64-resume-20261019/summarise-pairs.rb compiler "$out/samples.tsv" 7 > "$out/paired-summary.tsv"
shasum -a 256 -c "$work/compiler-pairs-driver.sha256" > "$work/compiler-pairs-driver-check"
printf 'seven default-policy complete direct compiler pairs passed identity and source/tool guards; review individual observations before acceptance\n' > "$out/DONE"
