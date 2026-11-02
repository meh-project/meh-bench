#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/main-canonical-storage
out=$work/seven-pairs
baseline=$base/main-relative-rpaths/selfhost/stages/third
candidate=$work/selfhost/stages/third
summary=/tmp/meh-arm64-resume-20261019/summarise-pairs.rb
[[ ( -f $work/wider/DONE || -f $work/checkpoint-audit/CHECKPOINT_AUDITED ) && -f $work/selfhost/DONE && ! -e $out ]] || { printf 'missing correctness proof or output already exists\n' >&2; exit 1; }
cd "$root"
git rev-parse HEAD > "$work/measurement-revision"
git status --short > "$work/measurement-status-before"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_PERF_SAMPLE_RSS
shasum -a 256 -c "$work/sources.sha256" > "$work/measurement-source-before-check"
shasum -a 256 -c "$work/wider/tools.sha256" > "$work/measurement-tools-before-check"
snapshot() {
	rg --files mehc stdlib bench/darwin-arm64/canonical_object_storage -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
}
snapshot > "$work/measurement-inventory-before.sha256"
shasum -a 256 "$0" "$baseline" "$candidate" "$summary" > "$work/measurement-inputs.sha256"
for name in opt llc clang clang++ llvm-mc llvm-strip llvm-objdump ld64.lld; do
	path=$(sh "$root/scripts/llvm-tool.sh" "$name")
	shasum -a 256 "$path" >> "$work/measurement-inputs.sha256"
done
pmset -g batt > "$work/measurement-power-before"
printf 'Serial complete direct compiler builds, seven alternating warm pairs after separate initial observations. Generic CPU, balanced optimisation, neon pipeline, full static runtime/stdlib. No tracing or allocation counters. Fixed cache/output pathname with separate per-builder cache contents. Filesystem caches retained, no physical cold-cache claim. Per-builder normalised output identity because object representation changes; existing harness checks generated compiler semantics and coroutine controls. No competing builds/tests/profiling. RSS is the timed job report, not heap or process-tree residency.\n' > "$work/measurement-policy"
bash "$root/bench/selfhost/compare-builders.sh" "$baseline" "$candidate" "$out" 7 neon per-builder
ruby "$summary" compiler "$out/samples.tsv" 7 > "$work/paired-summary.tsv"
shasum -a 256 -c "$work/sources.sha256" > "$work/measurement-source-after-check"
shasum -a 256 -c "$work/measurement-inputs.sha256" > "$work/measurement-inputs-after-check"
shasum -a 256 -c "$work/wider/tools.sha256" > "$work/measurement-tools-after-check"
snapshot > "$work/measurement-inventory-after.sha256"
cmp "$work/measurement-inventory-before.sha256" "$work/measurement-inventory-after.sha256"
git status --short > "$work/measurement-status-after"
cmp "$work/measurement-status-before" "$work/measurement-status-after"
[[ $(git rev-parse HEAD) == "$(cat "$work/measurement-revision")" ]] || { printf 'measurement revision changed\n' >&2; exit 1; }
pmset -g batt > "$work/measurement-power-after"
printf 'Seven compiler-build pairs recorded with closing source/tool/producer guards. Review individual times/RSS/sizes and confirm suspected regressions before promotion.\n' > "$work/MEASURED"
