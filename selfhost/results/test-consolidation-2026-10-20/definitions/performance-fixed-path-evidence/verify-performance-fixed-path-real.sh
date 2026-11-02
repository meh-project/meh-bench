#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review
out=$base/performance-fixed-path-real
producer=$base/main-compact-rollback/selfhost/stages/third
[[ -f $base/performance-harness-baseline/DONE && ! -e $out ]] || { echo 'baseline control incomplete or output exists' >&2; exit 1; }
mkdir "$out"
cd "$root"
git rev-parse HEAD HEAD:mehc HEAD:stdlib HEAD:scripts > "$out/revision-and-core-trees"
git status --short > "$out/status-before"
shasum -a 256 "$0" "$producer" bench/darwin-arm64/performance/run.sh tests/bench/performance_fixture_selection_test.sh > "$out/inputs.sha256"
shasum -a 256 -c "$base/main-compact-rollback/selfhost/stages.sha256" > "$out/producer-before-check"
unset MEH_BACKEND MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_LEAK MEH_PROFILE_OUTPUT MEH_PERF_SAMPLE_RSS MEH_BACKEND_OBJECT_ONLY MEH_CORO_STATS
export MEH_PERF_FIXTURES=hot_loop MEH_PERF_CPU=generic MEH_PERF_BASELINE_CPU=generic MEH_PERF_CANDIDATE_PIPELINE=neon MEH_PERF_BASELINE_PIPELINE=neon
printf 'Diagnostic harness control on one existing fixture. Baseline and candidate are the SAME verified main compiler image; all3roles prepare+warm1+cold1. No performance benefit or representative workload cost claim. Fixed active cache/output paths, isolated role contents and fresh per-row cold contents. Actual programme semantics, sections/disassembly and resource/phase data retained by existing harness.\n' > "$out/policy"
bash bench/darwin-arm64/performance/run.sh prepare "$producer" "$out/programmes" "$producer" > "$out/prepare.log" 2>&1 || { tail -n 60 "$out/prepare.log" >&2; exit 1; }
for mode in warm cold; do
 bash bench/darwin-arm64/performance/run.sh compile "$out/programmes" 1 "$mode" > "$out/$mode.log" 2>&1 || { tail -n 60 "$out/$mode.log" >&2; exit 1; }
done
reference=$out/programmes/builds/hot_loop/baseline-direct/program
for backend in baseline-direct darwin-arm64; do
 for image in "$out/programmes/builds/hot_loop/$backend/program" "$out/programmes/compile-warm/hot_loop/$backend/sample-1/program" "$out/programmes/compile-cold/hot_loop/$backend/sample-1/program"; do
  cmp "$reference" "$image" || { echo 'same-producer direct images differ between roles or cache modes' >&2; exit 1; }
 done
done
[[ ! -e $out/programmes/build-cache && ! -e $out/programmes/build-program ]] || { echo 'active build paths retained after success' >&2; exit 1; }
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
shasum -a 256 -c "$base/main-compact-rollback/selfhost/stages.sha256" > "$out/producer-after-check"
git rev-parse HEAD HEAD:mehc HEAD:stdlib HEAD:scripts > "$out/revision-and-core-trees-after"
cmp "$out/revision-and-core-trees" "$out/revision-and-core-trees-after"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
printf 'Nine real builds/executions pass on the existing hot_loop fixture. All6same-producer direct images are byte-identical across roles and preparation/warm/cold. LLVM semantics pass. All closing guards pass. No performance claim.\n' > "$out/DONE"
cat "$out/DONE"
