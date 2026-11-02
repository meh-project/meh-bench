#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261019/llvm-job-limit
built=$work/build-formatted
out=$work/compiler-confirmation
[[ -f $work/compiler-pairs/DONE && -f $work/validation/VALIDATED && ! -e $out ]]
cd "$root"
shasum -a 256 -c "$built/main-after.sha256" > "$work/main-before-confirmation-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$work/tree-before-confirmation-check"
shasum -a 256 -c "$built/builders.sha256" > "$work/builders-before-confirmation-check"
shasum -a 256 "$0" /tmp/meh-arm64-resume-20261019/summarise-pairs.rb > "$work/confirmation-driver.sha256"
printf 'Independent confirmation after preliminary seven-pair median paired+0.21755%% interval+0.09314..+0.38414%%. New full15alternating warm pairs and separate initial observations, not pooled with seven-pair cohort. Same preserved builder identities and exact frozen main compiler sources, generic balanced neon full static, default jobs unset and tracing disabled, filesystem caches retained. Same existing comparison harness with identical output policy; new fixed active cache/output pathname within this independent cohort. No compiled/runtime tests, compiler builds or other benchmarks concurrently. Restrict other host activity to brief read-only observation and evidence preparation. Do not attribute a cause or promote before final guards and interval review.\n' > "$work/confirmation-policy"
pmset -g batt > "$work/power-before-confirmation.txt"
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_BACKEND MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
bash "$root/bench/selfhost/compare-builders.sh" "$built/bin/predecessor" "$built/bin/candidate" "$out" 15 neon identical
shasum -a 256 -c "$built/main-after.sha256" > "$work/main-after-confirmation-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$work/tree-after-confirmation-check"
shasum -a 256 -c "$built/builders.sha256" > "$work/builders-after-confirmation-check"
shasum -a 256 -c "$work/confirmation-driver.sha256" > "$work/confirmation-driver-check"
ruby /tmp/meh-arm64-resume-20261019/summarise-pairs.rb compiler "$out/samples.tsv" 15 > "$out/paired-summary.tsv"
printf 'fifteen independent default-policy complete direct compiler pairs passed identity, source/compiler/tool guards; evaluate latency/RSS/size trade-off before promotion\n' > "$out/DONE"
