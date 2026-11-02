#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-llvm-job-limit-20261019
base=/tmp/meh-arm64-resume-20261019
old=$base/llvm-job-limit/build
work=$base/llvm-job-limit/build-formatted
seed=$base/llvm-ir-fragments/validation/bin/mehc
[[ -f $old/BUILT && ! -e $work ]]
mkdir -p "$work/bin" "$work/lib"
cd "$root"
ruby -e 'old=File.read(ARGV[0]); current=File.read(ARGV[1]); abort "unexpected source change" unless old == current + "\n"' "$old/llvm_jobs.meh" "$tree/mehc/llvm_jobs.meh"
shasum -a 256 -c "$old/main-after.sha256" > "$work/reused-predecessor-source-check"
shasum -a 256 -c "$old/builders.sha256" > "$work/reused-predecessor-binary-check"
cp "$old/bin/predecessor" "$work/bin/"
cp "$old/lib/"*.dylib "$work/lib/"
snapshot() {
 local directory=$1
 (cd "$directory" && git ls-files -z --cached --others --exclude-standard -- mehc stdlib tests bench) |
  while IFS= read -r -d '' file; do printf '%s\0' "$directory/$file"; done | xargs -0 shasum -a 256
}
snapshot "$root" > "$work/main-before.sha256"
snapshot "$tree" > "$work/tree-before.sha256"
git rev-parse HEAD > "$work/main-revision"
git -C "$tree" rev-parse HEAD > "$work/tree-revision"
cp "$tree/mehc/llvm_jobs.meh" "$tree/tests/toolchain/llvm_jobs_test.sh" "$tree/tests/toolchain/fixtures/llvm_jobs_unit.meh" "$work/"
git -C "$tree" diff HEAD > "$work/tracked.patch"
shasum -a 256 "$seed" "$0" "$work/lib/"*.dylib > "$work/tools.sha256"
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_LLVM_JOBS MEH_LLVM_SHARDS MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$old/cache
if ! (cd "$tree" && "$seed" build mehc --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$work/bin/candidate") > "$work/candidate.log" 2>&1; then
 tail -n 65 "$work/candidate.log" >&2
 exit 1
fi
shasum -a 256 "$work/bin/predecessor" "$work/bin/candidate" > "$work/builders.sha256"
snapshot "$root" > "$work/main-after.sha256"
snapshot "$tree" > "$work/tree-after.sha256"
cmp "$work/main-before.sha256" "$work/main-after.sha256"
cmp "$work/tree-before.sha256" "$work/tree-after.sha256"
shasum -a 256 -c "$work/tools.sha256" > "$work/tool-check"
[[ $(git rev-parse HEAD) == "$(cat "$work/main-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$work/tree-revision")" ]]
printf 'same-seed pair current after EOF formatting correction; predecessor reused only after source/binary checks; full profiles and broader gates remain\n' > "$work/BUILT"
