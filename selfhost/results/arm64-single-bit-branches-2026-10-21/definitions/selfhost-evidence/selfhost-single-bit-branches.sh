#!/usr/bin/env bash
set -euo pipefail
tree=/tmp/meh-arm64-single-bit-branches-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches
out=$base/selfhost
[[ -f $base/focused-v1/DONE && -f $base/policies/DONE && -f $base/range/DONE && ! -e $out ]] || { printf 'missing focused verification or existing output\n' >&2; exit 1; }
mkdir "$out"
cd "$tree"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS
snapshot() {
 rg --files mehc stdlib scripts bench/darwin-arm64 -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' -g '*.sh' -g '*.pl' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done
}
# Focused test-only revisions changed no compiler input since the fresh build.
awk '$2 !~ /^bench\//' "$base/build/sources.sha256" > "$out/compiler-inputs.sha256"
shasum -a 256 -c "$out/compiler-inputs.sha256" > "$out/input-before-check"
shasum -a 256 -c "$base/build/compiler.sha256" > "$out/compiler-before-check"
snapshot > "$out/sources.sha256"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
git diff --binary > "$out/source-before.patch"
export SELFHOST_SCRIPTS_DIR=$tree/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
shasum -a 256 "$0" "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh" "$SELFHOST_SCRIPTS_DIR/normalise-macho.pl" > "$out/tools.sha256"
if ! MEH_ARM64_PIPELINE=neon MEH_SELFHOST_STATIC=1 MEH_SELFHOST_CPU=generic selfhost_verify "$tree" "$base/build/mehc" "$out/stages" > "$out/verify.log" 2>&1; then
 cat "$out/verify.log" >&2; exit 1
fi
snapshot > "$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
shasum -a 256 -c "$base/build/compiler.sha256" > "$out/compiler-after-check"
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-after-check"
git status --short > "$out/status-after"
git diff --binary > "$out/source-after.patch"
cmp "$out/status-before" "$out/status-after"
cmp "$out/source-before.patch" "$out/source-after.patch"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf 'selfhost candidate revision changed\n' >&2; exit 1; }
shasum -a 256 "$out/stages/first" "$out/stages/second" "$out/stages/third" > "$out/stages.sha256"
printf 'Three fresh static experimental generations and strict normalised fixpoint pass with source/compiler/tool/revision/status guards. Performance and promotion remain unproven.\n' > "$out/DONE"
cat "$out/verify.log"
