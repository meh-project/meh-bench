#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/raw5-prototype
out="$work/publication"
compiler="$work/mehc-prototype"
timeout_bin=$(command -v gtimeout || command -v timeout)
mkdir "$out" "$out/inputs" "$out/builds" "$out/source" "$out/checks"
cp "$work/comparison/inputs/"*.meh "$out/inputs/"
cp "$root/stdlib/runtime/coro.meh" "$out/source/baseline-coro.meh"
cp "$work/inline-inside-coro.meh" "$out/source/inside-coro.meh"
cp "$work/inline-publication-coro.meh" "$out/source/final-coro.meh"
shasum -a 256 "$compiler" "$out/inputs/"*.meh "$out/source/"*.meh > "$out/inputs.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_CORO_STATS MEH_LEAK
unset MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$work/cache"
for variant in baseline inside final; do
 cp "$out/source/$variant-coro.meh" "$work/stdlib/runtime/coro.meh"
 mode=inline-five; if [[ $variant == baseline ]]; then mode=packed; fi
 for fixture in fanout spawnwarm; do
  binary="$out/builds/$fixture-$variant"
  echo "building publication $fixture $variant"
  # Keep input, stdlib and runtime-cache paths fixed across all three variants.
  if ! MEH_ARM64_CORO_ARGS="$mode" "$timeout_bin" -k 5 180 "$compiler" build "$work/comparison/inputs/$fixture.meh" \
   --stdlib "$work/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log" >&2; exit 1; fi
  if ! MEH_ARM64_CORO_ARGS="$mode" MEH_BACKEND_OBJECT_ONLY=1 "$compiler" build "$work/comparison/inputs/$fixture.meh" \
   --stdlib "$work/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary.o" > "$binary.object.log" 2>&1; then cat "$binary.object.log" >&2; exit 1; fi
  for procs in 1 2 4 10; do
   label="$fixture-$variant-$procs"
   if ! MEHPROCS="$procs" BENCH_TASKS=1000 "$timeout_bin" -k 5 30 "$binary" > "$out/checks/$label.stdout" 2> "$out/checks/$label.stderr"; then cat "$out/checks/$label.stdout" "$out/checks/$label.stderr" >&2; exit 1; fi
   [[ ! -s $out/checks/$label.stderr ]]
   awk -v f="$fixture" 'NR==1 {if($1!=f || $2!=1000 || $3!="->" || $4!=1000) exit 1} END{if(NR!=3) exit 1}' "$out/checks/$label.stdout"
  done
 done
done
for variant in inside final; do
 cmp "$out/builds/fanout-baseline.o" "$out/builds/fanout-$variant.o"
done
cmp "$out/builds/spawnwarm-inside.o" "$out/builds/spawnwarm-final.o"
cmp "$work/comparison/builds/spawnwarm-final.o" "$out/builds/spawnwarm-final.o"
cmp "$work/comparison/builds/spawnwarm-baseline.o" "$out/builds/spawnwarm-baseline.o"
shasum -a 256 "$out/builds/fanout-baseline" "$out/builds/fanout-final" "$out/builds/fanout-inside" \
 "$out/builds/spawnwarm-baseline" "$out/builds/spawnwarm-final" "$out/builds/spawnwarm-inside" > "$out/programs.sha256"
printf 'all24 benchmark checks passed; fanout caller objects identical; both inline spawnwarm caller objects identical; original packed callers reproduced\n' > "$out/PREPARED"
