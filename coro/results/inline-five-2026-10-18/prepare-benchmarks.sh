#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/raw5-prototype
out="$work/comparison"
compiler="$work/mehc-prototype"
[[ -f $work/verification/DONE ]]
mkdir "$out" "$out/inputs" "$out/builds" "$out/checks" "$out/diagnostics"
cp "$root/bench/coro/meh/fanout.meh" "$root/bench/coro/meh/spawnwarm.meh" "$out/inputs/"
git -C "$root" rev-parse HEAD > "$out/revision"
shasum -a 256 "$out/inputs/"*.meh "$compiler" > "$out/inputs.sha256"
"$compiler" version > "$out/compiler.version"
timeout_bin=$(command -v gtimeout || command -v timeout)
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY
unset MEH_PROFILE_OUTPUT MEH_CORO_STATS MEH_LEAK MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
unset MEH_ARENA_SIZE MEH_ARENA MEH_STACK_SIZE MEH_STACK_LIMIT
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$work/cache"
for variant in baseline final llvm; do
 mode=packed; backend=
 if [[ $variant == final ]]; then mode=inline-five; fi
 if [[ $variant == llvm ]]; then backend=llvm; fi
 for fixture in fanout spawnwarm; do
  binary="$out/builds/$fixture-$variant"
  echo "building $fixture $variant"
  if ! MEH_ARM64_CORO_ARGS="$mode" MEH_BACKEND="$backend" "$timeout_bin" -k 5 180 "$compiler" build "$out/inputs/$fixture.meh" \
   --stdlib "$work/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log" >&2; exit 1; fi
  if [[ $variant != llvm ]]; then
   if ! MEH_ARM64_CORO_ARGS="$mode" MEH_BACKEND_OBJECT_ONLY=1 "$compiler" build "$out/inputs/$fixture.meh" \
    --stdlib "$work/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary.o" > "$binary.object.log" 2>&1; then cat "$binary.object.log" >&2; exit 1; fi
   /opt/homebrew/opt/llvm/bin/llvm-objdump -dr "$binary.o" > "$binary.disassembly"
  fi
  for procs in 1 2 4 10; do
   label="$fixture-$variant-$procs"
   if ! MEHPROCS="$procs" BENCH_TASKS=1000 "$timeout_bin" -k 5 30 "$binary" > "$out/checks/$label.stdout" 2> "$out/checks/$label.stderr"; then cat "$out/checks/$label.stdout" "$out/checks/$label.stderr" >&2; exit 1; fi
   [[ ! -s $out/checks/$label.stderr ]]
   awk -v fixture="$fixture" 'NR==1 {if ($1!=fixture || $2!=1000 || $3!="->" || $4!=1000) exit 1} END {if(NR!=3) exit 1}' "$out/checks/$label.stdout"
  done
 done
 rg --files --no-ignore "$work/cache" -g libmeh_runtime.a | LC_ALL=C sort | while IFS= read -r archive; do shasum -a 256 "$archive"; done > "$out/$variant-runtime-archives.sha256"
done
cmp "$out/baseline-runtime-archives.sha256" "$out/final-runtime-archives.sha256"
cmp "$out/baseline-runtime-archives.sha256" "$out/llvm-runtime-archives.sha256"
cmp "$out/builds/fanout-baseline.o" "$out/builds/fanout-final.o"
! cmp -s "$out/builds/spawnwarm-baseline.o" "$out/builds/spawnwarm-final.o"
rg -q 'mehfn.spawnRaw5' "$out/builds/spawnwarm-final.disassembly"
! rg -q 'mehfn.spawnRaw5' "$out/builds/spawnwarm-baseline.disassembly"
rg -q 'ldur.*x4, \[x11, #-0x28\]' "$out/builds/spawnwarm-final.disassembly"
rg -q 'stur.*xzr, \[x11, #-0x28\]' "$out/builds/spawnwarm-final.disassembly"
shasum -a 256 "$out/builds/fanout-baseline" "$out/builds/fanout-final" "$out/builds/spawnwarm-baseline" "$out/builds/spawnwarm-final" > "$out/programs.sha256"
printf 'all24 benchmark checks passed; runtime archive reused exactly; fanout objects identical; spawnwarm raw5 transport verified\n' > "$out/PREPARED"
