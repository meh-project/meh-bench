#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-madd-factor-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/madd-factor
out=$work/fifteen-pairs
baseline=$base/single-bit-branches/selfhost/stages/third
candidate=$work/selfhost/stages/third
summary=/tmp/meh-arm64-resume-20261019/summarise-pairs.rb
[[ -f $work/MEASURED && -f $work/wider/DONE && -f $work/selfhost/DONE && ! -e $out ]] || { printf 'missing candidate correctness proof or output already exists\n' >&2; exit 1; }
cd "$root"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_PERF_SAMPLE_RSS MEH_CORO_STATS
snapshot() { git ls-files -z --cached --others --exclude-standard -- mehc stdlib scripts mehkfile | xargs -0 shasum -a 256; }
snapshot > "$work/confirmation-root-inputs-before.sha256"
git rev-parse HEAD > "$work/confirmation-root-revision"
git status --short > "$work/confirmation-root-status-before"
git -C "$tree" rev-parse HEAD > "$work/confirmation-candidate-revision"
git -C "$tree" status --short > "$work/confirmation-candidate-status-before"
(cd "$tree"; shasum -a 256 -c "$work/wider/inventory-after.sha256") > "$work/confirmation-candidate-input-before-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$work/confirmation-tools-before-check"
awk '$2 !~ /^bench\//' "$base/single-bit-branches/selfhost/sources.sha256" > "$work/confirmation-baseline-compiler-inputs.sha256"
(cd /tmp/meh-arm64-single-bit-branches-20261021; shasum -a 256 -c "$work/confirmation-baseline-compiler-inputs.sha256") > "$work/confirmation-baseline-source-before-check"
shasum -a 256 -c "$base/single-bit-branches/selfhost/stages.sha256" > "$work/confirmation-baseline-producer-before-check"
git -C /tmp/meh-arm64-single-bit-branches-20261021 rev-parse HEAD > "$work/confirmation-baseline-revision"
git -C /tmp/meh-arm64-single-bit-branches-20261021 status --short > "$work/confirmation-baseline-status-before"
shasum -a 256 "$0" "$baseline" "$candidate" "$summary" "$root/bench/selfhost/compare-builders.sh" > "$work/confirmation-drivers.sha256"
for tool_name in opt llc clang clang++ llvm-mc llvm-strip llvm-objdump ld64.lld; do
 tool_path=$(sh "$root/scripts/llvm-tool.sh" "$tool_name")
 shasum -a 256 "$tool_path" >> "$work/confirmation-drivers.sha256"
done
pmset -g batt > "$work/confirmation-power-before"
printf 'Serial complete compiler builds from one frozen main input and root stdlib, using preserved verified single-bit16third predecessor and MADD factor17third candidate. Independent fifteen alternating warm pairs to extend the seven-pair comparison; no pooling. Separate initial dependency-cache observations. Balanced, generic CPU via the verified CLI default (no explicit CPU flag), neon, full static libraries; tracing/counters/process sampling disabled. Fixed active cache/output pathname, separate per-builder dependency contents, filesystem caches retained, no physical cold-cache claim. Per-builder normalised output policy permits instruction-selection changes; Each compiler image is type-checked and normalised against its own initial golden image; initial images each build and execute the coroutine smoke programme; every sample validates runtime archives. Time-l job RSS is separate from root/tree residency and heap bytes. No competing builds/tests/profiling. No automatic promotion; confirm regressions with15pairs and report individual costs.\n' > "$work/confirmation-policy"
bash "$root/bench/selfhost/compare-builders.sh" "$baseline" "$candidate" "$out" 15 neon per-builder
ruby "$summary" compiler "$out/samples.tsv" 15 > "$work/confirmation-summary.tsv"
snapshot > "$work/confirmation-root-inputs-after.sha256"
cmp "$work/confirmation-root-inputs-before.sha256" "$work/confirmation-root-inputs-after.sha256"
(cd "$tree"; shasum -a 256 -c "$work/wider/inventory-after.sha256") > "$work/confirmation-candidate-input-after-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$work/confirmation-tools-after-check"
shasum -a 256 -c "$work/confirmation-drivers.sha256" > "$work/confirmation-driver-after-check"
git status --short > "$work/confirmation-root-status-after"
git -C "$tree" status --short > "$work/confirmation-candidate-status-after"
cmp "$work/confirmation-root-status-before" "$work/confirmation-root-status-after"
cmp "$work/confirmation-candidate-status-before" "$work/confirmation-candidate-status-after"
[[ $(git rev-parse HEAD) == "$(cat "$work/confirmation-root-revision")" ]] || { printf 'main revision changed during timing\n' >&2; exit 1; }
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$work/confirmation-candidate-revision")" ]] || { printf 'candidate revision changed during timing\n' >&2; exit 1; }
(cd /tmp/meh-arm64-single-bit-branches-20261021; shasum -a 256 -c "$work/confirmation-baseline-compiler-inputs.sha256") > "$work/confirmation-baseline-source-after-check"
shasum -a 256 -c "$base/single-bit-branches/selfhost/stages.sha256" > "$work/confirmation-baseline-producer-after-check"
git -C /tmp/meh-arm64-single-bit-branches-20261021 status --short > "$work/confirmation-baseline-status-after"
cmp "$work/confirmation-baseline-status-before" "$work/confirmation-baseline-status-after"
[[ $(git -C /tmp/meh-arm64-single-bit-branches-20261021 rev-parse HEAD) == "$(cat "$work/confirmation-baseline-revision")" ]] || { printf 'baseline source revision changed during timing\n' >&2; exit 1; }
pmset -g batt > "$work/confirmation-power-after"
printf 'Fifteen compiler-build pairs and closing source/producer/tool/revision checks passed. Programme runtime/RSS/size and separate profiling remain required before promotion.\n' > "$work/CONFIRMED"
