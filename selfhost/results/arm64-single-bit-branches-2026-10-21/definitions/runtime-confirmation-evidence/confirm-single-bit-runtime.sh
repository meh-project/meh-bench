#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-single-bit-branches-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/single-bit-branches
out=$work/runtime-confirmation
original=$work/programmes
[[ -f $work/PROGRAMMES_MEASURED && -f $out/READY && ! -e $out/measure && ! -e $work/RUNTIME_CONFIRMED ]] || { printf 'runtime confirmation is not ready or already exists\n' >&2; exit 1; }
cd "$root"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_PERF_SAMPLE_RSS MEH_CORO_STATS
ulimit -c 0
git rev-parse HEAD > "$out/root-revision"
git -C "$tree" rev-parse HEAD > "$out/candidate-revision"
git status --short > "$out/root-status-before"
git -C "$tree" status --short > "$out/candidate-status-before"
awk '$2 !~ /^bench\//' "$base/zero-branches/selfhost/sources.sha256" > "$out/baseline-compiler-inputs.sha256"
(cd /tmp/meh-arm64-zero-branches-20261020; shasum -a 256 -c "$out/baseline-compiler-inputs.sha256") > "$out/baseline-source-before-check"
shasum -a 256 -c "$base/zero-branches/selfhost/stages.sha256" > "$out/baseline-producer-before-check"
git -C /tmp/meh-arm64-zero-branches-20261020 rev-parse HEAD > "$out/baseline-revision"
git -C /tmp/meh-arm64-zero-branches-20261020 status --short > "$out/baseline-status-before"
for manifest in compiler fixtures prepared-inputs programs source-files; do
 shasum -a 256 -c "$original/$manifest.sha256" > "$out/original-$manifest-before-check"
 shasum -a 256 -c "$out/$manifest.sha256" > "$out/reused-$manifest-before-check"
done
shasum -a 256 -c "$work/programme-inputs-after.sha256" > "$out/root-input-before-check"
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$out/candidate-source-before-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$out/actual-tools-before-check"
shasum -a 256 "$0" "$base/prepare-single-bit-runtime-confirmation.rb" "$out/run-confirmation.sh" "$out/summarise-confirmation.rb" "$root/bench/darwin-arm64/performance/medians.awk" > "$out/drivers.sha256"
timeout_bin=$(command -v gtimeout || command -v timeout)
date_bin=$(command -v gdate)
shasum -a 256 "$timeout_bin" "$date_bin" /usr/bin/time /bin/sh /bin/bash >> "$out/drivers.sha256"
printf 'fixture\tbackend\tstatus\n' > "$out/reuse-validation.tsv"
while IFS= read -r fixture; do
 for backend in baseline-direct darwin-arm64; do
  cell=$out/reuse-validation/$fixture/$backend
  mkdir -p "$cell"
  if "$timeout_bin" -k 5 30 "$out/builds/$fixture/$backend/program" > "$cell/stdout" 2> "$cell/stderr"; then result=0; else result=$?; fi
  printf '%s\n' "$result" > "$cell/status"
  printf '%s\t%s\t%s\n' "$fixture" "$backend" "$result" >> "$out/reuse-validation.tsv"
  if [[ $result != 0 ]] || ! cmp -s "$out/inputs/$fixture.expected" "$cell/stdout" || [[ -s $cell/stderr ]]; then
   cat "$cell/stdout" "$cell/stderr" >&2
   printf 'reused image validation failed: %s/%s status %s\n' "$fixture" "$backend" "$result" >&2
   exit 1
  fi
 done
done < "$out/fixtures.txt"
shasum -a 256 -c "$out/programs.sha256" > "$out/reused-image-warmup-check"
pmset -g batt > "$out/power-before"
printf 'measure\n' > "$out/current"
if bash "$out/run-confirmation.sh" measure "$out" 15 20 > "$out/runtime.log" 2>&1; then
 printf 'Runtime confirmation sampling complete\n'
else
 result=$?
 tail -n 80 "$out/runtime.log" >&2
 exit "$result"
fi
ruby "$out/summarise-confirmation.rb" runtime "$out/measure/timings.tsv" 15 20 > "$out/paired-summary.tsv"
MEH_RUNTIME_CONFIRMATION_OUT="$out" ruby <<'RUBY'
require 'csv'
out = ENV.fetch('MEH_RUNTIME_CONFIRMATION_OUT')
rows = CSV.read("#{out}/measure/timings.tsv", headers: true, col_sep: "\t")
fixtures = File.readlines("#{out}/fixtures.txt", chomp: true)
raise 'expected numeric_arrays pairs' unless fixtures == ['numeric_arrays'] && rows.size == 30
expected = fixtures.flat_map do |fixture|
 (1..15).map do |sample|
  order = sample.odd? ? %w[baseline-direct darwin-arm64] : %w[darwin-arm64 baseline-direct]
  order.map { |backend| [fixture, sample, backend] }
 end
end.flatten(1)
actual = rows.map { |row| [row.fetch('fixture'), Integer(row.fetch('sample')), row.fetch('backend')] }
raise 'direct pair order is not alternating' unless actual == expected
raise 'runtime status/batch mismatch' unless rows.all? { |row| row.fetch('status') == '0' && row.fetch('batch_count') == '20' }
File.write("#{out}/pair-order-check", "numeric_arrays: fifteen strictly alternating direct pairs, twenty validated executions per role/sample,30rows/600executions. Original LLVM reference stays separate.\n")
RUBY
for manifest in compiler fixtures prepared-inputs programs source-files; do
 shasum -a 256 -c "$original/$manifest.sha256" > "$out/original-$manifest-after-check"
 shasum -a 256 -c "$out/$manifest.sha256" > "$out/reused-$manifest-after-check"
done
shasum -a 256 -c "$work/programme-inputs-after.sha256" > "$out/root-input-after-check"
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$out/candidate-source-after-check"
(cd "$tree"; shasum -a 256 -c "$work/wider/tools.sha256") > "$out/actual-tools-after-check"
shasum -a 256 -c "$out/drivers.sha256" > "$out/driver-after-check"
git status --short > "$out/root-status-after"
git -C "$tree" status --short > "$out/candidate-status-after"
cmp "$out/root-status-before" "$out/root-status-after"
cmp "$out/candidate-status-before" "$out/candidate-status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/root-revision")" ]] || { printf 'main revision changed during runtime confirmation\n' >&2; exit 1; }
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/candidate-revision")" ]] || { printf 'candidate revision changed during runtime confirmation\n' >&2; exit 1; }
(cd /tmp/meh-arm64-zero-branches-20261020; shasum -a 256 -c "$out/baseline-compiler-inputs.sha256") > "$out/baseline-source-after-check"
shasum -a 256 -c "$base/zero-branches/selfhost/stages.sha256" > "$out/baseline-producer-after-check"
git -C /tmp/meh-arm64-zero-branches-20261020 status --short > "$out/baseline-status-after"
cmp "$out/baseline-status-before" "$out/baseline-status-after"
[[ $(git -C /tmp/meh-arm64-zero-branches-20261020 rev-parse HEAD) == "$(cat "$out/baseline-revision")" ]] || { printf 'baseline source revision changed during timing\n' >&2; exit 1; }
pmset -g batt > "$out/power-after"
printf 'The positive-interval numeric_arrays workload completed fifteen alternating pairs with twenty executions, reused image validation, original/reused identities and closing source/producer/tool/revision checks. This completion marker does not assert a gain or promotion.\n' > "$out/DONE"
cp "$out/DONE" "$work/RUNTIME_CONFIRMED"
