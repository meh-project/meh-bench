#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/coro-loop-cache
out="$work/registered-rebaseline"
mkdir "$out" "$out/builders" "$out/inputs" "$out/builds" "$out/objects"
cp /tmp/meh-codegen-overhaul/preserved-carriers/fixpoint/third "$out/builders/baseline"
cp "$work/root-fixpoint/third" "$out/builders/candidate"
shasum -a 256 "$out/builders/"* > "$out/builders.sha256"
git -C "$root" rev-parse HEAD > "$out/revision"
uname -a > "$out/host"
sysctl -n machdep.cpu.brand_string >> "$out/host"
snapshot_root() { (cd "$root"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
snapshot_root > "$out/root-stdlib-before.sha256"
cp -R "$root/stdlib" "$out/stdlib"
snapshot() { (cd "$out"; rg --files stdlib -g "*.meh" -g "*.c" -g "*.h" -g "*.s" -g "*.ll" | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
snapshot > "$out/stdlib-before.sha256"
cmp "$out/root-stdlib-before.sha256" "$out/stdlib-before.sha256"
for fixture in fanout spawnwarm; do cp "$root/bench/coro/meh/$fixture.meh" "$out/inputs/"; done
shasum -a 256 "$out/inputs/"*.meh > "$out/inputs.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
unset MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE MEH_STACK_SIZE MEH_STACK_LIMIT
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
timeout_bin=$(command -v gtimeout || command -v timeout)
objdump=$(sh "$root/scripts/llvm-tool.sh" llvm-objdump)
ar_tool=$(sh "$root/scripts/llvm-tool.sh" llvm-ar)
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$root/scripts/selfhost-lib.sh"
printf 'fixture\tvariant\tnormalised_sha256\n' > "$out/normalised-hashes.tsv"
for variant in baseline candidate llvm; do
 compiler="$out/builders/$variant"; backend=
 if [[ $variant == llvm ]]; then compiler="$out/builders/candidate"; backend=llvm; fi
 for fixture in fanout spawnwarm; do
  binary="$out/builds/$fixture-$variant"
  echo "preparing $fixture $variant"
  if ! MEH_BACKEND=$backend "$timeout_bin" -k 5 240 "$compiler" build "$out/inputs/$fixture.meh" \
   --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force \
   -o "$out/current-program" > "$binary.build.log" 2>&1; then cat "$binary.build.log" >&2; exit 1; fi
  cp "$out/current-program" "$binary"
  printf '%s\t%s\t%s\n' "$fixture" "$variant" "$(selfhost_hash "$binary" "$out")" >> "$out/normalised-hashes.tsv"
  for workers in 1 2 4 10; do
   prefix="$out/builds/$fixture-$variant-$workers"
   if ! MEHPROCS=$workers BENCH_TASKS=1000 MEH_LEAK=1 "$timeout_bin" -k 5 30 "$binary" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1; fi
   printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected-leaks"
   cmp "$out/expected-leaks" "$prefix.stderr"
  done
  if [[ $variant == llvm ]]; then continue; fi
  archive=$(awk '$1=="BUILD" && $2~/\/runtime-static\/.*\/libmeh_runtime[.]a:$/ {sub(/:$/, "", $2); path=$2} END {if(!path) exit 1; print path}' "$binary.build.log")
  "$ar_tool" t "$archive" > "$out/runtime-$fixture-$variant.members"
  : > "$out/runtime-$fixture-$variant.sha256"
  member_index=0
  while IFS= read -r member; do
   member_index=$((member_index+1))
   digest=$("$ar_tool" p "$archive" "$member" | shasum -a 256)
   printf '%s\t%s\n' "$member_index" "${digest%% *}" >> "$out/runtime-$fixture-$variant.sha256"
  done < "$out/runtime-$fixture-$variant.members"
  ((member_index > 0))
  if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 "$timeout_bin" -k 5 90 "$compiler" build "$out/inputs/$fixture.meh" \
   --stdlib "$out/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/current-object.o" > "$binary.object.log" 2>&1; then cat "$binary.object.log" >&2; exit 1; fi
  cp "$out/current-object.o" "$out/objects/$fixture-$variant.o"
  "$objdump" -dr --no-show-raw-insn "$out/current-object.o" > "$out/objects/$fixture-$variant.disassembly"
 done
done
printf 'fixture\tcaller_objects_equal\tnormalised_programs_equal\n' > "$out/equivalence.tsv"
for fixture in fanout spawnwarm; do
 cmp "$out/runtime-$fixture-baseline.sha256" "$out/runtime-$fixture-candidate.sha256"
 objects=no; programs=no
 if cmp -s "$out/objects/$fixture-baseline.o" "$out/objects/$fixture-candidate.o"; then objects=yes; fi
 baseline=$(awk -F '\t' -v fixture="$fixture" '$1==fixture && $2=="baseline"{print $3}' "$out/normalised-hashes.tsv")
 candidate=$(awk -F '\t' -v fixture="$fixture" '$1==fixture && $2=="candidate"{print $3}' "$out/normalised-hashes.tsv")
 [[ -n $baseline && -n $candidate ]]
 if [[ $baseline == "$candidate" ]]; then programs=yes; fi
 printf '%s\t%s\t%s\n' "$fixture" "$objects" "$programs" >> "$out/equivalence.tsv"
done
snapshot > "$out/stdlib-after.sha256"
cmp "$out/stdlib-before.sha256" "$out/stdlib-after.sha256"
snapshot_root > "$out/root-stdlib-after.sha256"
cmp "$out/root-stdlib-before.sha256" "$out/root-stdlib-after.sha256"
shasum -a 256 -c "$out/builders.sha256" > "$out/builder-validation"
shasum -a 256 "$out/builds/"*-baseline "$out/builds/"*-candidate "$out/builds/"*-llvm > "$out/programs.sha256"
echo 'six builds and 24 preparation runs pass; native runtime objects match' > "$out/PREPARED"
