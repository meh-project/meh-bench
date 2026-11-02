#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261020/bloat-review/main-compact-rollback
out=$work/selfhost
[[ -f $work/build-DONE && -f $work/narrow-check/DONE && ! -e $out ]] || { printf 'missing fresh compiler/compact check or output already exists\n' >&2; exit 1; }
mkdir "$out"
cd "$root"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_PROFILE_OUTPUT MEH_MEMORY_STATS MEH_CORO_STATS
shasum -a 256 -c "$work/sources.sha256" > "$out/source-before-check"
shasum -a 256 -c "$work/compiler.sha256" > "$out/compiler-before-check"
shasum -a 256 "$0" "$root/scripts/selfhost-lib.sh" "$root/scripts/normalise-macho.pl" > "$out/inputs.sha256"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
git diff --binary > "$out/source-before.patch"
export SELFHOST_SCRIPTS_DIR=$root/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
if ! MEH_ARM64_PIPELINE=neon MEH_SELFHOST_STATIC=1 MEH_SELFHOST_CPU=generic selfhost_verify "$root" "$work/mehc" "$out/stages" > "$out/verify.log" 2>&1; then
 cat "$out/verify.log" >&2; exit 1
fi
shasum -a 256 -c "$work/sources.sha256" > "$out/source-after-check"
shasum -a 256 -c "$work/compiler.sha256" > "$out/compiler-after-check"
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-after-check"
git status --short > "$out/status-after"
git diff --binary > "$out/source-after.patch"
cmp "$out/status-before" "$out/status-after"
cmp "$out/source-before.patch" "$out/source-after.patch"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf 'selfhost revision changed\n' >&2; exit 1; }
shasum -a 256 "$out/stages/first" "$out/stages/second" "$out/stages/third" > "$out/stages.sha256"
printf 'Compact-layout rollback passes three fresh static generations, normalised fixpoint, source/compiler/input/revision guards.\n' > "$out/DONE"
cat "$out/verify.log"
