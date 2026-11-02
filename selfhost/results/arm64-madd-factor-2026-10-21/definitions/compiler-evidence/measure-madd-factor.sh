#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-madd-factor-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/madd-factor
out=$work/seven-pairs
baseline=$base/single-bit-branches/selfhost/stages/third
candidate=$work/selfhost/stages/third
summary=/tmp/meh-arm64-resume-20261019/summarise-pairs.rb
[[ -f $work/wider/DONE && -f $work/selfhost/DONE && ! -e $out ]] || { printf 'missing candidate correctness proof or output already exists\n' >&2; exit 1; }
cd "$root"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_PERF_SAMPLE_RSS MEH_CORO_STATS
snapshot() { git ls-files -z --cached --others --exclude-standard -- mehc stdlib scripts mehkfile | xargs -0 shasum -a 256; }
snapshot > "$work/measurement-root-inputs-before.sha256"
git rev-parse HEAD > "$work/measurement-root-revision"
git status --short > "$work/measurement-root-status-before"
git -C "$tree" rev-parse HEAD > "$work/measurement-candidate-revision"
git -C "$tree" status --short > "$work/measurement-candidate-status-before"
(cd "$tree"; shasum -a 256 -c "$work/wider/inventory-after.sha256") > "$work/measurement-candidate-input-before-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$work/measurement-tools-before-check"
awk '$2 !~ /^bench\//' "$base/single-bit-branches/selfhost/sources.sha256" > "$work/measurement-baseline-compiler-inputs.sha256"
(cd /tmp/meh-arm64-single-bit-branches-20261021; shasum -a 256 -c "$work/measurement-baseline-compiler-inputs.sha256") > "$work/measurement-baseline-source-before-check"
shasum -a 256 -c "$base/single-bit-branches/selfhost/stages.sha256" > "$work/measurement-baseline-producer-before-check"
git -C /tmp/meh-arm64-single-bit-branches-20261021 rev-parse HEAD > "$work/measurement-baseline-revision"
git -C /tmp/meh-arm64-single-bit-branches-20261021 status --short > "$work/measurement-baseline-status-before"
shasum -a 256 "$0" "$baseline" "$candidate" "$summary" "$root/bench/selfhost/compare-builders.sh" > "$work/measurement-drivers.sha256"
for tool_name in opt llc clang clang++ llvm-mc llvm-strip llvm-objdump ld64.lld; do
 tool_path=$(sh "$root/scripts/llvm-tool.sh" "$tool_name")
 shasum -a 256 "$tool_path" >> "$work/measurement-drivers.sha256"
done
pmset -g batt > "$work/measurement-power-before"
printf 'Serial complete compiler builds from one frozen main input and root stdlib, using preserved verified single-bit16third predecessor and MADD factor17third candidate. Seven alternating warm pairs plus separate initial dependency-cache observations. Balanced, generic CPU, neon, full static libraries; tracing/counters/process sampling disabled. Fixed active cache/output pathname, separate per-builder dependency contents, filesystem caches retained, no physical cold-cache claim. Per-builder normalised output policy permits instruction-selection changes; generated compiler semantic/coroutine and runtime-archive checks remain required. Time-l job RSS is separate from root/tree residency and heap bytes. No competing builds/tests/profiling. No automatic promotion; confirm regressions with15pairs and report individual costs.\n' > "$work/measurement-policy"
bash "$root/bench/selfhost/compare-builders.sh" "$baseline" "$candidate" "$out" 7 neon per-builder
ruby "$summary" compiler "$out/samples.tsv" 7 > "$work/paired-summary.tsv"
snapshot > "$work/measurement-root-inputs-after.sha256"
cmp "$work/measurement-root-inputs-before.sha256" "$work/measurement-root-inputs-after.sha256"
(cd "$tree"; shasum -a 256 -c "$work/wider/inventory-after.sha256") > "$work/measurement-candidate-input-after-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$work/measurement-tools-after-check"
shasum -a 256 -c "$work/measurement-drivers.sha256" > "$work/measurement-driver-after-check"
git status --short > "$work/measurement-root-status-after"
git -C "$tree" status --short > "$work/measurement-candidate-status-after"
cmp "$work/measurement-root-status-before" "$work/measurement-root-status-after"
cmp "$work/measurement-candidate-status-before" "$work/measurement-candidate-status-after"
[[ $(git rev-parse HEAD) == "$(cat "$work/measurement-root-revision")" ]] || { printf 'main revision changed during timing\n' >&2; exit 1; }
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$work/measurement-candidate-revision")" ]] || { printf 'candidate revision changed during timing\n' >&2; exit 1; }
(cd /tmp/meh-arm64-single-bit-branches-20261021; shasum -a 256 -c "$work/measurement-baseline-compiler-inputs.sha256") > "$work/measurement-baseline-source-after-check"
shasum -a 256 -c "$base/single-bit-branches/selfhost/stages.sha256" > "$work/measurement-baseline-producer-after-check"
git -C /tmp/meh-arm64-single-bit-branches-20261021 status --short > "$work/measurement-baseline-status-after"
cmp "$work/measurement-baseline-status-before" "$work/measurement-baseline-status-after"
[[ $(git -C /tmp/meh-arm64-single-bit-branches-20261021 rev-parse HEAD) == "$(cat "$work/measurement-baseline-revision")" ]] || { printf 'baseline source revision changed during timing\n' >&2; exit 1; }
pmset -g batt > "$work/measurement-power-after"
printf 'Seven compiler-build pairs and closing source/producer/tool/revision checks passed. Programme runtime/RSS/size and separate profiling remain required before promotion.\n' > "$work/MEASURED"
