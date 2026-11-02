#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-declared-names
base=$main/.bench-work/evidence/arm64-declared-names
shasum -a 256 -c "$base/helper-inputs.sha256" > "$base/helper-inputs-before-resume"
# The two lookup builds/executions/leak checks completed before the sparse
# checkout's missing class_identity fixture stopped the independent family.
compiler=$base/compiler-wrapper
stdlib=$root/stdlib
timeout=gtimeout
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
tmp=$(mktemp -d "$base/tmp/constructor-resume.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
awk '/^build_run\(\)/ {copying=1} copying {print}' "$root/tests/toolchain/class_constructor_test.sh" > "$base/constructor-tail.sh"
shasum -a 256 "$0" "$base/constructor-tail.sh" "$root/tests/lang/class_identity.meh" > "$base/family-inputs.sha256"
source "$base/constructor-tail.sh"
shasum -a 256 -c "$base/helper-inputs.sha256" > "$base/helper-inputs-after"
shasum -a 256 -c "$base/family-inputs.sha256" > "$base/family-inputs-after"
touch "$base/HELPERS-DONE"
