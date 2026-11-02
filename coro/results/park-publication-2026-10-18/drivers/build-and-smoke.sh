#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/coro-loop-cache/park-publication-prototype
compiler=/tmp/meh-codegen-overhaul/coro-loop-cache/root-fixpoint/third
mkdir "$out/inputs" "$out/builds" "$out/objects" "$out/smokes"
for fixture in numeric_leaf fanout spawnwarm; do cp "$root/bench/coro/meh/$fixture.meh" "$out/inputs/"; done
shasum -a 256 "$compiler" "$out/inputs/"* > "$out/input-and-compiler.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
unset MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE MEH_STACK_SIZE MEH_STACK_LIMIT
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
timeout_bin=$(command -v gtimeout || command -v timeout)
for variant in baseline candidate; do
 if [[ $variant == candidate ]]; then ruby "$out/apply-candidate.rb"; fi
 (cd "$out"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$out/$variant-stdlib.sha256"
 for fixture in numeric_leaf fanout spawnwarm; do
  prefix="$out/builds/$fixture-$variant"
  echo "Building $fixture $variant"
  if ! "$timeout_bin" -k 5 240 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-program" > "$prefix.log" 2>&1; then cat "$prefix.log" >&2; exit 1; fi
  cp "$out/current-program" "$prefix"
  if ! MEH_BACKEND_OBJECT_ONLY=1 "$timeout_bin" -k 5 90 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-object.o" > "$prefix.object.log" 2>&1; then cat "$prefix.object.log" >&2; exit 1; fi
  cp "$out/current-object.o" "$out/objects/$fixture-$variant.o"
  for workers in 1 2 4 10; do
   families=(0)
   if [[ $fixture == numeric_leaf ]]; then families=(0 1); fi
   for family in "${families[@]}"; do
    smoke="$out/smokes/$fixture-$variant-$workers-$family"
    if ! MEHPROCS=$workers BENCH_TASKS=1000 BENCH_COUNT=1000 BENCH_FAMILY=$family MEH_LEAK=1 "$timeout_bin" -k 5 30 "$prefix" > "$smoke.stdout" 2> "$smoke.stderr"; then cat "$smoke.stdout" "$smoke.stderr" >&2; exit 1; fi
    printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected-leaks"
    cmp "$out/expected-leaks" "$smoke.stderr"
   done
  done
  if [[ $variant == candidate ]]; then cmp "$out/objects/$fixture-baseline.o" "$out/objects/$fixture-candidate.o"; fi
 done
 echo "$variant build and smoke checks complete"
done
shasum -a 256 -c "$out/input-and-compiler.sha256" > "$out/input-validation"
shasum -a 256 "$out/builds/"*-baseline "$out/builds/"*-candidate > "$out/programs.sha256"
echo 'six builds, 32 zero-leak smokes and three byte-identical caller objects pass' > "$out/BUILD-DONE"
