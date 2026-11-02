#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/scope-block-cache
compiler=/tmp/meh-codegen-overhaul/worker-start-gate/fixpoint/third
mkdir "$out/inputs" "$out/builds" "$out/objects" "$out/smokes"
for fixture in fanout spawnwarm numeric_leaf; do cp "$root/bench/coro/meh/$fixture.meh" "$out/inputs/"; done
shasum -a 256 "$compiler" "$out/inputs/"* > "$out/input-and-compiler.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
unset MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE MEH_STACK_SIZE MEH_STACK_LIMIT
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
for variant in baseline candidate; do
 for file in coro.meh coro_pool.meh; do cp "$out/variants/$variant/$file" "$out/stdlib/runtime/$file"; done
 for fixture in fanout spawnwarm numeric_leaf; do
  prefix="$out/builds/$fixture-$variant"
  if ! gtimeout -k 5 240 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-program" > "$prefix.log" 2>&1; then cat "$prefix.log" >&2; exit 1; fi
  cp "$out/current-program" "$prefix"
  if ! MEH_BACKEND_OBJECT_ONLY=1 gtimeout -k 5 90 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-object.o" > "$prefix.object.log" 2>&1; then cat "$prefix.object.log" >&2; exit 1; fi
  cp "$out/current-object.o" "$out/objects/$fixture-$variant.o"
  if [[ $variant == candidate ]]; then cmp "$out/objects/$fixture-baseline.o" "$out/objects/$fixture-candidate.o"; fi
  for workers in 1 2 4 10; do
   families=(0); if [[ $fixture == numeric_leaf ]]; then families=(0 1); fi
   for family in "${families[@]}"; do
    smoke="$out/smokes/$fixture-$variant-$workers-$family"
    if ! MEHPROCS=$workers BENCH_TASKS=1000 BENCH_COUNT=1000 BENCH_FAMILY=$family MEH_LEAK=1 gtimeout -k 5 30 "$prefix" > "$smoke.stdout" 2> "$smoke.stderr"; then cat "$smoke.stdout" "$smoke.stderr" >&2; exit 1; fi
    printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected-leaks"
    cmp "$out/expected-leaks" "$smoke.stderr"
   done
  done
 done
 echo "$variant builds and 16 smokes pass"
done
shasum -a 256 -c "$out/input-and-compiler.sha256" > "$out/input-validation"
shasum -a 256 "$out/builds/"*-baseline "$out/builds/"*-candidate > "$out/programs.sha256"
echo complete > "$out/BUILD-DONE"
