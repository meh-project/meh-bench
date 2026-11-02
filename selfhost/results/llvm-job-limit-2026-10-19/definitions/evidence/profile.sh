#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261019
work=$base/llvm-job-limit
built=$work/build-formatted
probe=$base/llvm-memory-probe/profile.sh
[[ -f $built/BUILT && ! -e $work/profile-default && ! -e $work/profile-four-jobs ]]
cd "$root"
shasum -a 256 -c "$built/main-after.sha256" > "$work/main-before-profile-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$work/tree-before-profile-check"
shasum -a 256 -c "$built/builders.sha256" > "$work/builders-before-profile-check"
shasum -a 256 "$0" "$probe" > "$work/profile-driver.sha256"
printf 'same candidate compiler and frozen input; serial diagnostic full LLVM builds; ten partitions in both; first unset MEH_LLVM_JOBS (default), then MEH_LLVM_JOBS=4; observer/tracing; no throughput claim from ordered single observations; exact output content required after UUID/signature normalisation\n' > "$work/profile-policy"
env -u MEH_LLVM_JOBS bash "$probe" "$built/bin/candidate" "$work/profile-default" 10
MEH_LLVM_JOBS=4 bash "$probe" "$built/bin/candidate" "$work/profile-four-jobs" 10
for name in profile-default profile-four-jobs; do
 rg -q '^MEH_METRIC 10 shards .* llvm-shards$' "$work/$name/build.stderr"
 shasum -a 256 "$work/$name/mehc" >> "$work/profile-outputs.sha256"
done
export SELFHOST_SCRIPTS_DIR=$root/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
selfhost_compare "$work/profile-default/mehc" "$work/profile-four-jobs/mehc" "$work" > "$work/profile-content-check" 2>&1
for name in profile-default profile-four-jobs; do
 printf '%s  %s\n' "$(selfhost_hash "$work/$name/mehc" "$work")" "$name" >> "$work/profile-output-content.sha256"
done
shasum -a 256 -c "$built/main-after.sha256" > "$work/main-after-profile-check"
shasum -a 256 -c "$built/tree-after.sha256" > "$work/tree-after-profile-check"
shasum -a 256 -c "$work/profile-driver.sha256" > "$work/profile-driver-check"
printf 'two same-candidate ten-partition profiles pass output identity and source/tool guards; classify active-job bounds and review RAM/phase costs; broader semantic/self-host and repeated timings remain\n' > "$work/PROFILED"
