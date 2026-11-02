#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/coro-loop-cache/park-publication-prototype
compiler=/tmp/meh-codegen-overhaul/coro-loop-cache/root-fixpoint/third
[[ -s $out/regressions/DONE ]]
ruby "$out/apply-third-candidate.rb"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
unset MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE MEH_STACK_SIZE MEH_STACK_LIMIT
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
for fixture in numeric_leaf fanout spawnwarm; do
 prefix="$out/builds/$fixture-candidate3"
 echo "Building $fixture candidate3"
 if ! gtimeout -k 5 240 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-program" > "$prefix.log" 2>&1; then cat "$prefix.log" >&2; exit 1; fi
 cp "$out/current-program" "$prefix"
 if ! MEH_BACKEND_OBJECT_ONLY=1 gtimeout -k 5 90 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-object.o" > "$prefix.object.log" 2>&1; then cat "$prefix.object.log" >&2; exit 1; fi
 cp "$out/current-object.o" "$out/objects/$fixture-candidate3.o"
 cmp "$out/objects/$fixture-baseline.o" "$out/objects/$fixture-candidate3.o"
 for workers in 1 2 4 10; do
  families=(0); if [[ $fixture == numeric_leaf ]]; then families=(0 1); fi
  for family in "${families[@]}"; do
   smoke="$out/smokes/$fixture-candidate3-$workers-$family"
   if ! MEHPROCS=$workers BENCH_TASKS=1000 BENCH_COUNT=1000 BENCH_FAMILY=$family MEH_LEAK=1 gtimeout -k 5 30 "$prefix" > "$smoke.stdout" 2> "$smoke.stderr"; then cat "$smoke.stdout" "$smoke.stderr" >&2; exit 1; fi
   cmp "$out/expected-leaks" "$smoke.stderr"
  done
 done
done
(cd "$out"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$out/candidate3-stdlib.sha256"
shasum -a 256 "$out/builds/"*-baseline "$out/builds/"*-candidate "$out/builds/"*-candidate3 > "$out/programs-candidate3.sha256"
echo 'three caller objects match and 16 leak-enabled smokes pass' > "$out/BUILD3-DONE"
