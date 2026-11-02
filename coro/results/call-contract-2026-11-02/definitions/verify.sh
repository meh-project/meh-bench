#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-call-contract"
export MEH="$work/compiler" MEH_CACHE_DIR="$work/verification-cache"
for backend in native llvm; do
 export MEH_BACKEND=
 if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
 for test in coro_arena_stress stack_migration frame_root_homes select_unbuffered_direct; do
  if [[ $backend == native && ${SKIP_NATIVE_DONE:-} == 1 ]]; then continue; fi
  log="$work/logs/$backend-$test.log"
  if ! bash "tests/concurrency/${test}_test.sh" "$MEH" > "$log" 2>&1; then cat "$log"; exit 1; fi
  echo "passed $backend $test"
 done
 for fixture in scoped_owner_cancel; do
  if [[ $backend == native && ${SKIP_NATIVE_DONE:-} == 1 ]]; then continue; fi
  log="$work/logs/$backend-$fixture"
  "$MEH" build "$PWD/tests/concurrency/$fixture.meh" --runtime full -Obalanced --force -o "$work/bin/$backend-$fixture" > "$log.build" 2>&1 || { cat "$log.build"; exit 1; }
  MEHPROCS=2 MEH_LEAK=1 gtimeout -k 5 60 "$work/bin/$backend-$fixture" > "$log.run" 2>&1 || { cat "$log.run"; exit 1; }
  echo "passed $backend $fixture"
 done
for config in 2:1 4:1 4:0; do
 log="$work/logs/$backend-scoped-close-${config/:/-}.log"
 MEHPROCS=${config%:*} MEH_ARENA=${config#*:} "$MEH" test "$PWD/tests/concurrency/scoped_close_broadcast.meh" --force > "$log" 2>&1 || { cat "$log"; exit 1; }
 rg -q 'ok testScopedCloseBroadcast' "$log"
done
echo "passed $backend scoped close broadcast"
 "$MEH" test "$PWD/tests/concurrency/state_transitions.meh" --timeout 60 --force > "$work/logs/$backend-state.log" 2>&1 || { cat "$work/logs/$backend-state.log"; exit 1; }
 echo "passed $backend state transitions"
done
for test in darwin_arm64_coroutine_arguments darwin_arm64_coroutine_scalar_inline coro_context_abi; do
 log="$work/logs/$test.log"
 if ! bash "tests/toolchain/${test}_test.sh" "$MEH" "$work/source/stdlib" > "$log" 2>&1; then cat "$log"; exit 1; fi
 echo "passed $test"
done
bash tests/toolchain/morestack_migration_test.sh "$work/source/stdlib" > "$work/logs/morestack_migration.log" 2>&1
bash tests/security/native_relocation_test.sh > "$work/logs/native-relocation.log" 2>&1
