#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-resume-fastpath"
export MEH="$work/compiler"
for variant in llvm-candidate; do
 export RESUME_VARIANT=$variant
 for test in state_transitions coro_arena_stress stack_migration frame_root_homes scoped_owner_cancel scoped_close_broadcast select_unbuffered_direct; do
    log="$work/logs/test-$variant-$test.log"
  if [[ $variant == control && $test != scoped_owner_cancel && $test != scoped_close_broadcast && $test != select_unbuffered_direct ]]; then continue; fi
  script="tests/concurrency/${test}_test.sh"
  if [[ $test == state_transitions || $test == scoped_owner_cancel || $test == scoped_close_broadcast ]]; then script="$work/fixtures/${test}_test.sh"; fi
  if ! bash "$script" "$MEH" > "$log" 2>&1; then cat "$log"; exit 1; fi
  echo "passed $variant $test"
 done
done
