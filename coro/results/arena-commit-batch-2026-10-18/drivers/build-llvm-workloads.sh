#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/arena-commit-batch
compiler=/tmp/meh-codegen-overhaul/coro-loop-cache/root-fixpoint/third
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_BACKEND=llvm MEH_CACHE_DIR="$out/llvm-cache"
for variant in baseline candidate; do
 cp "$out/original.meh" "$out/stdlib/runtime/coro_arena.meh"
 if [[ $variant == candidate ]]; then cp "$out/candidate.meh" "$out/stdlib/runtime/coro_arena.meh"; fi
 prefix="$out/builds/spawnwarm-llvm-$variant"
 if ! gtimeout -k 5 240 "$compiler" build "$out/inputs/spawnwarm.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-llvm-program" > "$prefix.log" 2>&1; then cat "$prefix.log" >&2; exit 1; fi
 cp "$out/current-llvm-program" "$prefix"
 for workers in 1 2 4 10; do
  smoke="$out/smokes/spawnwarm-llvm-$variant-$workers"
  if ! MEHPROCS=$workers BENCH_TASKS=1000 MEH_LEAK=1 gtimeout -k 5 30 "$prefix" > "$smoke.stdout" 2> "$smoke.stderr"; then cat "$smoke.stdout" "$smoke.stderr" >&2; exit 1; fi
  cmp "$out/expected-leaks" "$smoke.stderr"
 done
 echo "LLVM $variant built and smoke checked"
done
shasum -a 256 "$out/builds/"*-llvm-baseline "$out/builds/"*-llvm-candidate > "$out/llvm-programs.sha256"
echo complete > "$out/LLVM-BUILD-DONE"
