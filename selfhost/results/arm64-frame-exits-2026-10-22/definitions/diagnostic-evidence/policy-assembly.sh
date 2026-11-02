#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-frame-exits
out=$base/policy-assembly
[[ -f $base/memory/DONE ]] || exit 1
mkdir "$out"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR=$out/cache TMPDIR=$base/compare-tmp MEH_LLVM_PREFIX=$base/assembly/toolchain
unset MEH_BACKEND MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_RUNTIME MEH_RUNTIME_LIB
shasum -a 256 "$0" "$base/assembly/toolchain/bin/llvm-mc" "$base/baseline/mehc" "$base/mehc" "$root/bench/darwin-arm64/defer_return.meh" "$root/tests/toolchain/fixtures/arm64_machine_allocation.meh" > "$out/inputs.sha256"
for policy in address thread cortex-a76; do
 fixture=$root/bench/darwin-arm64/defer_return.meh
 set -- --sanitize="$policy"
 if [[ $policy == cortex-a76 ]]; then fixture=$root/tests/toolchain/fixtures/arm64_machine_allocation.meh; set -- --cpu cortex-a76; fi
 for role in baseline candidate; do
  compiler=$base/baseline/mehc; [[ $role != candidate ]] || compiler=$base/mehc
  cell=$out/$policy-$role
  mkdir "$cell"
  export MEH_CAPTURE_DIR=$cell
  if ! gtimeout -k 5 90 "$compiler" build "$fixture" --stdlib "$root/stdlib" --runtime full -Obalanced --force -o "$out/program.o" "$@" > "$cell/build.log" 2>&1; then cat "$cell/build.log" >&2; exit 1; fi
  [[ -s $cell/assembly.s ]] || exit 1
 done
 cmp "$out/$policy-baseline/assembly.s" "$out/$policy-candidate/assembly.s" || exit 1
 printf '%s: identical assembly\n' "$policy"
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
touch "$out/DONE"
