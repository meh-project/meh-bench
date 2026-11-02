#!/usr/bin/env bash
# Reuse validated prepared executables with more work per observation.
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261019
original="$work/runtime-confirmation"
out="$work/runtime-maps-extended"
[[ $(cat "$work/evidence-stage") == complete && ! -e $out ]]
[[ -f $original/measure/COMPLETE && -f $original/programme-rss/DONE ]]
shasum -a 256 -c "$original/programs.sha256" > "$work/maps-program-validation-before"
mkdir "$out"
# This is an explicit subset view; identities continue to point to the original
# compiler, source snapshots and executable files. No executable is rebuilt.
for file in READY prepare.tsv backends.txt compiler-path.txt compiler.sha256 fixtures.sha256 \
	prepared-inputs.sha256 programs.sha256 source-revision.txt source-status.txt source.patch \
	source-patch.sha256 source-files.sha256 cpus.tsv pipelines.tsv host.txt; do
	cp "$original/$file" "$out/$file"
done
ln -s "$original/builds" "$out/builds"
ln -s "$original/inputs" "$out/inputs"
printf 'numeric_maps\n' > "$out/fixtures.txt"
printf 'Derived subset of %s; unchanged original executables/manifests; numeric_maps only; 25 rotating samples of 20 executions, increasing per-batch work; original 15x5 observations retained separately\n' "$original" > "$out/derived-policy"
shasum -a 256 "$out/fixtures.txt" "$out/derived-policy" > "$out/derived-scope.sha256"
unset MEH_PERF_FIXTURES MEH_PERF_SAMPLE_RSS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
bash "$root/bench/darwin-arm64/performance/run.sh" measure "$out" 25 20
shasum -a 256 -c "$original/programs.sha256" > "$work/maps-program-validation-after"
shasum -a 256 -c "$out/derived-scope.sha256" > "$out/derived-scope-validation"
ruby "$work/summarise-pairs.rb" runtime "$out/measure/timings.tsv" 25 20 > "$work/runtime-maps-paired-summary.tsv"
cat "$work/runtime-maps-paired-summary.tsv"
