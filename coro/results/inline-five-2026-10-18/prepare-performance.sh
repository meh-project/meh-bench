#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/raw5-current
out="$work/performance"
compiler=/tmp/meh-codegen-overhaul/raw5-install/bin/mehc
timeout_bin=$(command -v gtimeout || command -v timeout)
mkdir "$out" "$out/inputs" "$out/builds" "$out/checks"
cp -R "$root/stdlib" "$out/stdlib"
cp "$root/bench/coro/meh/fanout.meh" "$root/bench/coro/meh/spawnwarm.meh" "$out/inputs/"
cp /tmp/meh-codegen-overhaul/raw5-prototype/publication/source/baseline-coro.meh "$out/stdlib/runtime/coro.meh"
cp "$out/stdlib/runtime/coro.meh" "$out/original-coro.meh"
shasum -a 256 "$compiler" "$out/inputs/"*.meh > "$out/inputs.sha256"
git -C "$root" rev-parse HEAD > "$out/revision"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_CORO_STATS MEH_LEAK
unset MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
build() {
 local fixture="$1" variant="$2" mode="$3" backend="$4"
 local binary="$out/builds/$fixture-$variant"
 echo "building confirmation $fixture $variant"
 if ! MEH_ARM64_CORO_ARGS="$mode" MEH_BACKEND="$backend" "$timeout_bin" -k 5 180 "$compiler" build "$out/inputs/$fixture.meh" \
  --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log" >&2; exit 1; fi
 if [[ $variant != llvm ]]; then
  if ! MEH_ARM64_CORO_ARGS="$mode" MEH_BACKEND_OBJECT_ONLY=1 "$compiler" build "$out/inputs/$fixture.meh" \
   --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary.o" > "$binary.object.log" 2>&1; then cat "$binary.object.log" >&2; exit 1; fi
 fi
 for procs in 1 2 4 10; do
  label="$fixture-$variant-$procs"
  if ! MEHPROCS="$procs" BENCH_TASKS=1000 "$timeout_bin" -k 5 30 "$binary" > "$out/checks/$label.stdout" 2> "$out/checks/$label.stderr"; then cat "$out/checks/$label.stdout" "$out/checks/$label.stderr" >&2; exit 1; fi
  [[ ! -s $out/checks/$label.stderr ]]
  awk -v f="$fixture" 'NR==1 {if($1!=f || $2!=1000 || $3!="->" || $4!=1000) exit 1} END{if(NR!=3) exit 1}' "$out/checks/$label.stdout"
 done
}
for fixture in fanout spawnwarm; do build "$fixture" baseline packed ''; done
cp "$root/stdlib/runtime/coro.meh" "$out/stdlib/runtime/coro.meh"
for fixture in fanout spawnwarm; do build "$fixture" final inline-five ''; done
cp "$out/original-coro.meh" "$out/stdlib/runtime/coro.meh"
for fixture in fanout spawnwarm; do build "$fixture" llvm packed llvm; done
cmp "$out/builds/fanout-baseline.o" "$out/builds/fanout-final.o"
shasum -a 256 "$out/builds/fanout-baseline" "$out/builds/fanout-final" "$out/builds/fanout-llvm" \
 "$out/builds/spawnwarm-baseline" "$out/builds/spawnwarm-final" "$out/builds/spawnwarm-llvm" > "$out/programs.sha256"
printf 'original runtime baseline and LLVM reference plus inline-five built; all24 benchmark checks passed; fanout caller objects identical\n' > "$out/PREPARED"
