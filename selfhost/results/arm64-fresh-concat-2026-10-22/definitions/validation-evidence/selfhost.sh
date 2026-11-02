#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-fresh-concat
out=$main/.bench-work/evidence/arm64-fresh-concat/selfhost
base=$main/.bench-work/evidence/arm64-fresh-concat
[[ -f $base/SEVEN-DONE ]] || exit 1
# The prior identical static gate retained 61,242,736 payload bytes across three
# generations/caches; allow 50 MB transient plus margin in a 125 MB reserve.
# The hard workspace ceiling remains 3,000,000,000 bytes.
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 )) || exit 1
mkdir -p "$out/tmp"
cd "$root"
git rev-parse HEAD > "$base/selfhost-revision"
git status --porcelain > "$base/selfhost-status"
[[ ! -s $base/selfhost-status ]] || exit 1
git ls-files -z mehc stdlib scripts | xargs -0 shasum -a 256 > "$base/selfhost-sources.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_SELFHOST_STATIC=1 MEH_SELFHOST_CPU=generic TMPDIR=$out/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX MEH_BACKEND_OBJECT_ONLY
export SELFHOST_SCRIPTS_DIR=$root/scripts
source "$root/scripts/selfhost-lib.sh"
shasum -a 256 "$base/selfhost.sh" "$base/compiler-pairs/builders/baseline" "$root/scripts/selfhost-lib.sh" "$root/scripts/normalise-macho.pl" > "$base/selfhost-inputs.sha256"
selfhost_verify "$root" "$base/compiler-pairs/builders/baseline" "$out/stages"
shasum -a 256 -c "$base/selfhost-inputs.sha256" > "$base/selfhost-inputs-after"
shasum -a 256 -c "$base/selfhost-sources.sha256" > "$base/selfhost-sources-after"
shasum -a 256 "$out/stages/first" "$out/stages/second" "$out/stages/third" > "$base/selfhost-producers.sha256"
touch "$out/DONE"
