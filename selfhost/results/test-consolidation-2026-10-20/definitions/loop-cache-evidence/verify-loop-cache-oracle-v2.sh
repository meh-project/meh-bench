#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-arm64-resume-20261020/bloat-review/loop-cache-oracle-v2
producer=/tmp/meh-arm64-resume-20261020/bloat-review/main-compact-rollback/selfhost/stages/third
cd "$root"
[[ ! -e $out/DONE && ! -e $out/build-calls.tsv ]] || { echo 'verification output exists' >&2; exit 1; }
git diff --quiet -- mehc stdlib scripts || { echo 'compiler inputs changed' >&2; exit 1; }
git rev-parse HEAD HEAD:mehc HEAD:stdlib HEAD:scripts > "$out/revision-and-core-trees"
git status --short > "$out/status-before"
shasum -a 256 "$0" "$producer" "$out/compiler.sh" bench/darwin-arm64/loop_induction_cache.meh bench/darwin-arm64/run.sh bench/darwin-arm64/runner/checks/08_numeric_codegen.sh bench/darwin-arm64/runner/checks/08_loop_cache.sh bench/darwin-arm64/runner/loop-cache-homes.pl > "$out/inputs.sha256"
MEH_ARM64_PIPELINE=neon MEH_VALIDATION_COMPILER="$producer" MEH_LOOP_BUILD_TRACE="$out/build-calls.tsv" MEHC="$out/compiler.sh" \
 bash bench/darwin-arm64/run.sh check_loop_induction_cache check_loop_state_cache > "$out/check.log" 2>&1 || { tail -n 70 "$out/check.log" >&2; exit 1; }
[[ $(wc -l < "$out/build-calls.tsv") -eq 3 ]] || { cat "$out/build-calls.tsv" >&2; echo 'expected shared setup with three builds' >&2; exit 1; }
[[ $(awk -F '\t' '$1=="direct" && $2=="stack" {n++} END{print n+0}' "$out/build-calls.tsv") -eq 1 ]] || { echo 'object control lost stack mode' >&2; exit 1; }
[[ $(awk -F '\t' '$1=="direct" && $2=="neon" {n++} END{print n+0}' "$out/build-calls.tsv") -eq 1 ]] || { echo 'semantic control lost full allocation' >&2; exit 1; }
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
git diff --quiet -- mehc stdlib scripts || { echo 'compiler inputs changed' >&2; exit 1; }
git rev-parse HEAD HEAD:mehc HEAD:stdlib HEAD:scripts > "$out/revision-and-core-trees-after"
cmp "$out/revision-and-core-trees" "$out/revision-and-core-trees-after"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
printf 'Both existing loop families, direct/LLVM semantics, home/exit/order/fallback assertions and negative parser controls pass; exactly3builds instead of6, compiler sources unchanged.\n' > "$out/DONE"
cat "$out/check.log"
