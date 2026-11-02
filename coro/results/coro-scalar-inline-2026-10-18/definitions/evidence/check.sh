#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-coro-scalar-inline-20261018
root=/Users/orb/src/meh
compiler="$out/candidate"
objdump=$(sh "$root/scripts/llvm-tool.sh" llvm-objdump)
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-checks"
if [[ ${SKIP_FUNCTIONAL:-0} != 1 ]]; then
for backend in native llvm; do
 selected=''; if [[ $backend == llvm ]]; then selected=llvm; fi
 if ! MEH_BACKEND=$selected "$compiler" build "$out/check.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/check-$backend" > "$out/check-$backend.build.log" 2>&1; then cat "$out/check-$backend.build.log"; exit 1; fi
 for workers in 1 2 4 10; do
  MEHPROCS=$workers MEH_LEAK=1 MEH_ARENA_SIZE=1280 gtimeout -k 5 30 "$out/check-$backend" > "$out/check-$backend-$workers.stdout" 2> "$out/check-$backend-$workers.stderr"
  printf 'coroutine scalar inline calls ok\n' | cmp - "$out/check-$backend-$workers.stdout"
  printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' | cmp - "$out/check-$backend-$workers.stderr"
 done
 echo "$backend functional checks passed"
done
fi
for variant in baseline candidate debug undefined thread; do
 builder="$compiler"; flags=()
 if [[ $variant == baseline ]]; then builder=/tmp/meh-correctness-global-isolation/sdk/bin/mehc; fi
 if [[ $variant == debug ]]; then flags=(--debug-info); fi
 if [[ $variant == undefined || $variant == thread ]]; then flags=(--sanitize="$variant"); fi
 if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 "$builder" build "$out/check.meh" --stdlib "$root/stdlib" -Obalanced --force -o "$out/$variant.o" ${flags[@]+"${flags[@]}"} > "$out/$variant-object.log" 2>&1; then cat "$out/$variant-object.log"; exit 1; fi
 for name in fastPath dynamicPath fallbackPath unsignedPath narrowPath assignmentPath conditionalPath ninePath negatePath complementPath repeatedPath shiftPath wrappingPath; do
  "$objdump" -dr --disassemble-symbols="_$name" "$out/$variant.o" > "$out/$variant-$name.s"
 done
 if [[ $variant == candidate ]]; then
  ! rg -q '(bl|b)[[:space:]]+.*<_step>|ARM64_RELOC_BRANCH26[[:space:]]+_step([[:space:]]|$)' "$out/$variant-fastPath.s"
  ! rg -q '(bl|b)[[:space:]]+.*<_step>|ARM64_RELOC_BRANCH26[[:space:]]+_step([[:space:]]|$)' "$out/$variant-dynamicPath.s"
  rg -q 'ARM64_RELOC_BRANCH26[[:space:]]+_mehfn.divZero' "$out/$variant-dynamicPath.s"
  for pair in fallbackPath:step unsignedPath:unsignedStep narrowPath:narrowStep assignmentPath:assignmentStep conditionalPath:conditionalStep ninePath:nineStep; do
   name=${pair%:*}; target=${pair#*:}
   rg -q "(bl|b)[[:space:]]+.*<_$target>|ARM64_RELOC_BRANCH26[[:space:]]+_$target([[:space:]]|$)" "$out/$variant-$name.s"
  done
 else
  rg -q '(bl|b)[[:space:]]+.*<_step>|ARM64_RELOC_BRANCH26[[:space:]]+_step([[:space:]]|$)' "$out/$variant-fastPath.s"
 fi
 echo "$variant object checks passed"
done
for site in callee caller; do
 fixture="$root/bench/darwin-arm64/local_scalar_call_inline_zero.meh"; line=3
 if [[ $site == caller ]]; then fixture="$root/bench/darwin-arm64/local_scalar_call_inline_caller_zero.meh"; line=9; fi
 perl -pe 's/^fn main\(\)/fn runCase()/' "$fixture" > "$out/zero-$site.meh"
 cat >> "$out/zero-$site.meh" <<'MEH'
fn TrapWorker(done:chan[int64]) { done <- runCase() }
fn main() int64
{
 done = new(chan[int64], 1)
 task = co TrapWorker(done)
 result = <-done
 wait(task)
 ret result
}
MEH
 for backend in native llvm; do
  selected=''; location="$out/zero-$site.meh"; if [[ $backend == llvm ]]; then selected=llvm; location=source; fi
  binary="$out/zero-$site-$backend"
  if ! MEH_BACKEND=$selected "$compiler" build "$out/zero-$site.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log"; exit 1; fi
  set +e
  gtimeout -k 5 30 perl -e 'my $p=shift; system {$p} $p; my $s=$?; exit(($s&127)?128+($s&127):$s>>8)' "$binary" > "$binary.stdout" 2> "$binary.stderr"
  status=$?
  set -e
  [[ $status == 134 && ! -s $binary.stdout ]]
  [[ $(head -1 "$binary.stderr") == "runtime: integer division by zero at $location:$line" ]]
  echo "$backend $site trap passed"
 done
done
