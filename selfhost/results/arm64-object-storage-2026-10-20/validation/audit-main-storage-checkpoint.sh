#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261020/bloat-review/main-canonical-storage
run=$work/wider
out=$work/checkpoint-audit
driver=/tmp/meh-arm64-resume-20261020/bloat-review/run-wider-main-storage.sh
fail() { printf 'checkpoint audit: %s\n' "$*" >&2; exit 1; }
[[ -f $run/original-exit-status && $(cat "$run/original-exit-status") == 1 ]] || fail 'original terminal status must be preserved'
[[ ! -e $out && ! -e $run/DONE && -f $run/source-after.patch && ! -s $run/source-after.patch ]] || fail 'unexpected original completion state'
mkdir -p "$out"
cd "$root"
awk '/^run / {print $2 " passed"}' "$driver" > "$out/expected-gates"
[[ $(wc -l < "$out/expected-gates") -eq 22 ]] || fail 'unexpected gate inventory'
cmp "$out/expected-gates" "$run/summary" || fail 'functional gate results differ'
check_log() {
	local manifest=$1 log=$2
	awk -v expected="$(wc -l < "$manifest")" '/: OK$/ {ok++} END {if(NR!=expected || ok!=NR)exit 1}' "$log" || fail "original closing check failed: $log"
}
check_log "$work/sources.sha256" "$run/source-after-check"
check_log "$run/tools.sha256" "$run/tool-after-check"
check_log "$run/root-stdlib.sha256" "$run/root-stdlib-after-check"
shasum -a 256 -c "$work/sources.sha256" > "$out/source-check" || fail 'source hash mismatch'
shasum -a 256 -c "$run/tools.sha256" > "$out/tool-check" || fail 'tool hash mismatch'
shasum -a 256 -c "$run/root-stdlib.sha256" > "$out/stdlib-check" || fail 'stdlib hash mismatch'
git ls-files --cached --others --exclude-standard -z -- mehc stdlib scripts mehkfile bench/darwin-arm64/canonical_object_storage bench/darwin-arm64/check_canonical_object_storage.sh | xargs -0 shasum -a 256 | LC_ALL=C sort > "$out/current-source-inventory.sha256"
LC_ALL=C sort "$work/sources.sha256" > "$out/original-source-inventory.sha256"
cmp "$out/original-source-inventory.sha256" "$out/current-source-inventory.sha256" || fail 'source inventory/content changed'
original=$(cat "$run/revision")
checkpoint=$(cat "$work/checkpoint-revision")
[[ $original == "$(cat "$work/checkpoint-parent")" ]] || fail 'unexpected checkpoint parent'
[[ $(git rev-parse "$checkpoint^1") == "$original" ]] || fail 'checkpoint ancestry changed'
[[ $(git rev-parse HEAD) != "$original" ]] || fail 'expected metadata transition missing'
git merge-base --is-ancestor "$checkpoint" HEAD || fail 'checkpoint is not an ancestor'
git rev-parse "$original:tests" > "$out/original-tests-tree"
git rev-parse "$checkpoint:tests" > "$out/checkpoint-tests-tree"
cmp "$out/original-tests-tree" "$out/checkpoint-tests-tree" || fail 'test scripts/fixtures changed in checkpoint'
if cmp -s "$work/selfhost/source-before.patch" "$run/source-after.patch"; then fail 'expected dirty-diff transition missing'; fi
git rev-parse HEAD > "$out/audited-revision"
git show -s --format=fuller "$checkpoint" > "$out/checkpoint-commit"
git diff --stat "$original" "$checkpoint" > "$out/checkpoint-stat"
git status --short > "$out/status"
shasum -a 256 "$0" "$driver" > "$out/audit-tools.sha256"
cp "$run/original-exit-status" "$run/summary" "$out/"
cat > "$out/README.txt" <<'REPORT'
All22 functional test drivers returned success, in the exact original driver order. The original unchanged runner exited1 at its final dirty-diff comparison: the user requested an immediate main checkpoint while it was running, changing its original non-empty working diff into an empty diff. Its source, tool and stdlib closing checks completed successfully. The original status/logs are preserved, and original DONE is absent; this is not a relabelled successful original run.

The unequal HEAD condition did not stop this Apple Bash3.2 run; the subsequent external cmp caught the metadata change. This independent audit uses explicit failure paths for conditional checks. It verifies all22 driver results, original closing-check logs, source/tool/library hashes again, the complete source-file inventory/content, and the deliberate checkpoint ancestry. Compiled source and fixture bytes are unchanged. The tracked tests tree is identical before and after the checkpoint. Existing excluded LLVM union-list/nested-child cases remain excluded, not counted as covered.

This audit accepts the correctness evidence across that explicit metadata transition. It does not claim controlled performance acceptance, heap measurements, or promotion of the experimental shared stdlib import policy. No passed compiler build was repeated merely to change HEAD metadata. Individual test assertions still have their own scope; inventory/consolidation work is separate.
REPORT
printf 'All22 functional-driver results and independent source/tool/library/inventory/checkpoint audit passed; original runner status remains1 at the deliberate dirty-diff transition.\n' > "$out/CHECKPOINT_AUDITED"
(cd "$out"; find . -type f ! -name SHA256SUMS -exec shasum -a 256 {} + | LC_ALL=C sort > SHA256SUMS)
cat "$out/CHECKPOINT_AUDITED"
