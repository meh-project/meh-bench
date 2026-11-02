#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-single-bit-branches-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/single-bit-branches
out=$work/programmes
baseline=$base/zero-branches/selfhost/stages/third
candidate=$work/selfhost/stages/third
summary=/tmp/meh-arm64-resume-20261019/summarise-pairs.rb
[[ -f $work/MEASURED && -f $work/CONFIRMED && -f $work/wider/DONE && -f $work/focused-v2/DONE && ! -e $out ]] || { printf 'missing completed compiler cohorts or correctness evidence or output already exists\n' >&2; exit 1; }
cd "$root"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_PERF_SAMPLE_RSS MEH_PERF_FIXTURES MEH_CORO_STATS
export MEH_PERF_CPU=generic MEH_PERF_BASELINE_CPU=generic MEH_PERF_CANDIDATE_PIPELINE=neon MEH_PERF_BASELINE_PIPELINE=neon
snapshot() { git ls-files -z --cached --others --exclude-standard -- mehc stdlib scripts mehkfile bench/darwin-arm64/performance | xargs -0 shasum -a 256; }
snapshot > "$work/programme-inputs-before.sha256"
git rev-parse HEAD > "$work/programme-root-revision"
git status --short > "$work/programme-root-status-before"
git -C "$tree" rev-parse HEAD > "$work/programme-candidate-revision"
git -C "$tree" status --short > "$work/programme-candidate-status-before"
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$work/programme-candidate-before-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$work/programme-tools-before-check"
awk '$2 !~ /^bench\//' "$base/zero-branches/selfhost/sources.sha256" > "$work/programme-baseline-compiler-inputs.sha256"
(cd /tmp/meh-arm64-zero-branches-20261020; shasum -a 256 -c "$work/programme-baseline-compiler-inputs.sha256") > "$work/programme-baseline-source-before-check"
shasum -a 256 -c "$base/zero-branches/selfhost/stages.sha256" > "$work/programme-baseline-producer-before-check"
git -C /tmp/meh-arm64-zero-branches-20261020 rev-parse HEAD > "$work/programme-baseline-revision"
git -C /tmp/meh-arm64-zero-branches-20261020 status --short > "$work/programme-baseline-status-before"
shasum -a 256 "$0" "$baseline" "$candidate" "$summary" "$root/bench/darwin-arm64/performance/run.sh" "$root/bench/darwin-arm64/performance/medians.awk" > "$work/programme-drivers.sha256"
pmset -g batt > "$work/programme-power-before"
printf 'All thirteen existing workloads after seven-pair and independent fifteen-pair compiler cohorts and focused width/conversion extension, fresh matched predecessor-direct/current-direct/current-LLVM preparation, balanced/generic/neon and full static libraries. Seven rotating phase-instrumented warm compilation profiles, followed by seven rotating runtime samples of twenty executions. Compilation profile wall/phase values include tracing and are separate from ordinary compiler-build throughput; root/tree sampling disabled here. Timed runtime job RSS is separate from direct-programme/heap measurements. Filesystem caches retained; no physical cold-cache claim. Original CPU/decode baseline stays separate and is reused, not pooled. Preserve every individual workload cost and confirm regressions with15pairs; extend unresolved small comparisons. No automatic promotion.\n' > "$work/programme-policy"
run() {
 local name=$1
 shift
 printf '%s\n' "$name" > "$work/programme-current"
 if ! "$@" > "$work/programme-$name.log" 2>&1; then tail -n 80 "$work/programme-$name.log" >&2; return 1; fi
}
run prepare bash "$root/bench/darwin-arm64/performance/run.sh" prepare "$candidate" "$out" "$baseline"
run compile bash "$root/bench/darwin-arm64/performance/run.sh" compile "$out" 7 warm
run runtime bash "$root/bench/darwin-arm64/performance/run.sh" measure "$out" 7 20
ruby "$summary" runtime "$out/measure/timings.tsv" 7 20 > "$work/programme-paired-summary.tsv"
snapshot > "$work/programme-inputs-after.sha256"
cmp "$work/programme-inputs-before.sha256" "$work/programme-inputs-after.sha256"
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$work/programme-candidate-after-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$work/programme-tools-after-check"
shasum -a 256 -c "$out/programs.sha256" > "$work/programme-binary-after-check"
shasum -a 256 -c "$work/programme-drivers.sha256" > "$work/programme-driver-after-check"
git status --short > "$work/programme-root-status-after"
git -C "$tree" status --short > "$work/programme-candidate-status-after"
cmp "$work/programme-root-status-before" "$work/programme-root-status-after"
cmp "$work/programme-candidate-status-before" "$work/programme-candidate-status-after"
[[ $(git rev-parse HEAD) == "$(cat "$work/programme-root-revision")" ]] || { printf 'programme main revision changed\n' >&2; exit 1; }
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$work/programme-candidate-revision")" ]] || { printf 'programme candidate revision changed\n' >&2; exit 1; }
(cd /tmp/meh-arm64-zero-branches-20261020; shasum -a 256 -c "$work/programme-baseline-compiler-inputs.sha256") > "$work/programme-baseline-source-after-check"
shasum -a 256 -c "$base/zero-branches/selfhost/stages.sha256" > "$work/programme-baseline-producer-after-check"
git -C /tmp/meh-arm64-zero-branches-20261020 status --short > "$work/programme-baseline-status-after"
cmp "$work/programme-baseline-status-before" "$work/programme-baseline-status-after"
[[ $(git -C /tmp/meh-arm64-zero-branches-20261020 rev-parse HEAD) == "$(cat "$work/programme-baseline-revision")" ]] || { printf 'baseline source revision changed during timing\n' >&2; exit 1; }
pmset -g batt > "$work/programme-power-after"
printf 'Thirteen-workload preparation, instrumented compilation profiles, ordinary runtime samples and closing guards pass. Separate profiles and cost acceptance remain required.\n' > "$work/PROGRAMMES_MEASURED"
