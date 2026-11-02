#!/usr/bin/env bash
# Run the remaining baseline measurements serially after the live builder job.
set -euo pipefail
[[ $# == 1 && $1 =~ ^[1-9][0-9]*$ ]]
parent_job=$1
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261019
builders="$work/builders-seven-pairs"
profile="$work/profiles"
prepared="$work/runtime-confirmation"
cd "$root"
revision=$(git rev-parse HEAD)
printf 'waiting-builders\n' > "$work/evidence-stage"
while kill -0 "$parent_job" 2>/dev/null; do sleep 2; done
[[ -f $builders/DONE ]]
printf 'profiling-builders\n' > "$work/evidence-stage"
bash "$work/profile-builders.sh" "$builders/builders/baseline" "$builders/builders/candidate" "$profile" > "$work/profiles.log" 2>&1
printf 'preparing-runtime-fixtures\n' > "$work/evidence-stage"
unset MEH_PERF_FIXTURES MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_PROFILE_OUTPUT MEH_TRACE_PHASES
export MEH_PERF_CPU=generic MEH_PERF_BASELINE_CPU=generic
export MEH_PERF_CANDIDATE_PIPELINE=neon MEH_PERF_BASELINE_PIPELINE=neon
bash bench/darwin-arm64/performance/run.sh prepare "$builders/builders/candidate" "$prepared" "$builders/builders/baseline" > "$work/runtime-prepare.log" 2>&1
printf 'measuring-runtime-15\n' > "$work/evidence-stage"
bash bench/darwin-arm64/performance/run.sh measure "$prepared" 15 5 > "$work/runtime-confirmation.log" 2>&1
printf 'profiling-fixture-builds\n' > "$work/evidence-stage"
MEH_PERF_SAMPLE_RSS=1 bash bench/darwin-arm64/performance/run.sh compile "$prepared" 1 warm > "$work/fixture-profiles.log" 2>&1
printf 'measuring-direct-programme-rss\n' > "$work/evidence-stage"
bash "$work/measure-program-rss.sh" "$prepared" > "$work/programme-rss.log" 2>&1
shasum -a 256 -c "$prepared/source-files.sha256" > "$work/source-validation-after-evidence"
[[ $(git rev-parse HEAD) == "$revision" ]]
printf 'complete\n' > "$work/evidence-stage"
printf 'baseline evidence collection complete; inspect every result and archive before backend edits\n'
