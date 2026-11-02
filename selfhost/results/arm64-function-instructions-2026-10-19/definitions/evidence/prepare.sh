#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-function-instructions-v3-20261019
base=/tmp/meh-arm64-resume-20261019
work=$base/arm64-function-instructions-v3/preparation
seed=$base/llvm-ir-fragments/validation/bin/mehc
[[ -f $base/llvm-memory-probe/TEN-WORKERS-DONE && ! -e $work ]]
[[ -f $base/llvm-memory-probe/four-workers/DONE ]]
[[ -f $base/llvm-job-limit/compiler-confirmation/DONE && -f $base/llvm-job-limit/validation/VALIDATED ]]
mkdir -p "$work/bin" "$work/checks" "$work/lib"
cd "$root"
snapshot() {
 local directory=$1
 (cd "$directory" && git ls-files -z --cached --others --exclude-standard -- mehc stdlib tests bench) |
  while IFS= read -r -d '' file; do printf '%s\0' "$directory/$file"; done | xargs -0 shasum -a 256
}
snapshot "$root" > "$work/main-before.sha256"
snapshot "$tree" > "$work/tree-before.sha256"
git rev-parse HEAD > "$work/main-revision"
git -C "$tree" rev-parse HEAD > "$work/tree-revision"
git -C "$tree" diff > "$work/source.patch"
cp "$root/mehc/libmeh_runtime.dylib" "$root/mehc/libmeh_std.dylib" "$work/lib/"
shasum -a 256 "$seed" "$0" "$base/arm64-function-instructions/equivalence.sh" "$base/capture-link.sh" "$work/lib/"*.dylib > "$work/tools.sha256"
run() {
 local name=$1
 shift
 printf '%s\n' "$name" > "$work/stage"
 if ! "$@" > "$work/checks/$name.log" 2>&1; then
  tail -n 65 "$work/checks/$name.log" >&2
  printf 'preparation failed: %s\n' "$name" >&2
  return 1
 fi
 printf '%s passed\n' "$name" | tee -a "$work/summary"
}
unset MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_BACKEND
run machine-effects bash "$tree/tests/toolchain/arm64_machine_test.sh" "$seed" "$root/stdlib"
run machine-allocation bash "$tree/tests/toolchain/arm64_machine_allocation_test.sh" "$seed" "$root/stdlib"
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$work/build-cache
build() {
 (cd "$1" && "$seed" build mehc --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$2")
}
run predecessor-build build "$root" "$work/bin/predecessor"
run candidate-build build "$tree" "$work/bin/mehc"
shasum -a 256 "$work/bin/predecessor" "$work/bin/mehc" > "$work/builders.sha256"
run assembly-equivalence bash "$base/arm64-function-instructions/equivalence.sh" "$work/bin/predecessor" "$work/bin/mehc" "$work/equivalence"
snapshot "$root" > "$work/main-after.sha256"
snapshot "$tree" > "$work/tree-after.sha256"
cmp "$work/main-before.sha256" "$work/main-after.sha256"
cmp "$work/tree-before.sha256" "$work/tree-after.sha256"
shasum -a 256 -c "$work/tools.sha256" > "$work/tool-check"
shasum -a 256 -c "$work/builders.sha256" > "$work/builder-check"
[[ $(git rev-parse HEAD) == "$(cat "$work/main-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$work/tree-revision")" ]]
printf 'machine/allocation units and 13-workload/full-compiler exact assembly/object equivalence passed; paired compilation measurements and broader controls still required\n' > "$work/PREPARED"
