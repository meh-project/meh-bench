#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/coro-loop-cache
out="$work/broad-validation"
mkdir "$out" "$out/inputs" "$out/builders" "$out/builds"
trap 'status=$?; if ((status != 0)); then echo "validation exited $status" > "$out/FAILED"; fi' EXIT
snapshot() { (cd "$root"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
snapshot > "$out/root-before.sha256"
(cd "$work"; shasum -a 256 -c source-inplace.sha256) > "$out/private-source-validation"
cp /tmp/meh-codegen-overhaul/preserved-carriers/fixpoint/third "$out/builders/baseline"
cp "$work/mehc-inplace" "$out/builders/candidate"
shasum -a 256 "$out/builders/"* > "$out/builders.sha256"
fixtures=(hot_loop float_math string_scan interface_dispatch numeric_arrays numeric_maps numeric_calls parse_records syntax_tool)
for fixture in "${fixtures[@]}"; do cp "$root/bench/darwin-arm64/performance/$fixture.meh" "$root/bench/darwin-arm64/performance/$fixture.expected" "$out/inputs/"; done
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
timeout_bin=$(command -v gtimeout || command -v timeout)
for variant in baseline candidate llvm; do
 compiler="$out/builders/$variant"; backend=
 if [[ $variant == llvm ]]; then compiler="$out/builders/baseline"; backend=llvm; fi
 for fixture in "${fixtures[@]}"; do
  binary="$out/builds/$fixture-$variant"
  echo "preparing $fixture $variant"
  if ! MEH_BACKEND=$backend "$timeout_bin" -k 5 240 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log" >&2; exit 1; fi
  "$timeout_bin" -k 5 30 "$binary" > "$binary.stdout" 2> "$binary.stderr"
  cmp "$out/inputs/$fixture.expected" "$binary.stdout"
  [[ ! -s $binary.stderr ]]
 done
 if [[ $variant != llvm ]]; then
  archive=$(awk '$1=="BUILD" && $2~/\/runtime-static\/.*\/libmeh_runtime[.]a:$/ {sub(/:$/, "", $2); path=$2} END {if(!path) exit 1; print path}' "$binary.build.log")
  : > "$out/runtime-$variant.sha256"
  /opt/homebrew/opt/llvm/bin/llvm-ar t "$archive" > "$out/runtime-$variant.members"
  member_index=0
  while IFS= read -r member; do
   member_index=$((member_index+1))
   digest=$(/opt/homebrew/opt/llvm/bin/llvm-ar p "$archive" "$member" | shasum -a 256)
   printf '%s\t%s\n' "$member_index" "${digest%% *}" >> "$out/runtime-$variant.sha256"
  done < "$out/runtime-$variant.members"
  ((member_index > 0))
 fi
done
cmp "$out/runtime-baseline.sha256" "$out/runtime-candidate.sha256"
shasum -a 256 "$out/builds/"*-baseline "$out/builds/"*-candidate "$out/builds/"*-llvm > "$out/programs.sha256"
snapshot > "$out/root-after-preparation.sha256"
cmp "$out/root-before.sha256" "$out/root-after-preparation.sha256"
echo 'all 27 preparations pass; native runtime objects match' > "$out/PREPARED"
bash "$work/measure-broad.sh"
mkdir "$out/checks"
run_step() {
 local name=$1; shift
 echo "$name: started"
 if ! "$@" > "$out/checks/$name.log" 2>&1; then cat "$out/checks/$name.log" >&2; return 1; fi
 echo "$name: passed"; echo passed > "$out/checks/$name.PASS"
}
compiler="$out/builders/candidate"
for name in arm64_machine arm64_machine_allocation darwin_arm64_coroutine_leaf_allocation darwin_arm64_coroutine_arguments darwin_arm64_neon darwin_arm64_dynlib_arguments darwin_arm64_c_extern_tuple_records darwin_arm64_interface_tuple_coroutines darwin_arm64_debug_info darwin_arm64_asan darwin_arm64_ubsan; do
 run_step "$name" bash "$root/tests/toolchain/${name}_test.sh" "$compiler" "$root/stdlib"
done
snapshot > "$out/root-after.sha256"
cmp "$out/root-before.sha256" "$out/root-after.sha256"
(cd "$work"; shasum -a 256 -c source-inplace.sha256) > "$out/private-source-validation-after"
shasum -a 256 -c "$out/builders.sha256" > "$out/builder-validation"
echo complete > "$out/DONE"
