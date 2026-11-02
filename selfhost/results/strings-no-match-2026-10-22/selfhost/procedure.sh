#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/strings-no-match
base=$main/.bench-work/evidence/strings-no-match
out=$base/selfhost
producer=$base/mehc
[[ -f $base/SEVEN-DONE && -f $base/micro/CONFIRMED && ! -e $out ]]
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 ))
mkdir -p "$out/tmp"
export TMPDIR=$out/tmp
cd "$root"
git diff --exit-code
git rev-parse HEAD > "$out/revision-before"
rg --files mehc stdlib scripts | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done > "$out/sources.sha256"
shasum -a 256 "$producer" "$base/selfhost.sh" > "$out/inputs.sha256"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT MEH_MODULE_CACHE CXX
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_SELFHOST_STATIC=1 MEH_SELFHOST_CPU=generic SELFHOST_SCRIPTS_DIR=$root/scripts
source "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
selfhost_verify "$root" "$producer" "$out/stages" > "$out/selfhost.log" 2>&1
"$out/stages/third" check "$root/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$out/validation" 2>&1
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
shasum -a 256 -c "$out/sources.sha256" > "$out/sources-after-check"
git rev-parse HEAD > "$out/revision-after"
cmp "$out/revision-before" "$out/revision-after"
shasum -a 256 "$out/stages/third" > "$out/producer.sha256"
touch "$out/DONE"
