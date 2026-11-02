#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-field-indexes
out=$base/assembly
baseline=$main/.bench-work/evidence/arm64-string-result-accumulators/mehc-optimised
candidate=$base/mehc
mkdir -p "$out/toolchain/bin" "$out/tmp"
llvm=/opt/homebrew/opt/llvm/bin
for name in clang clang++ opt llc llvm-strip ld64.lld; do ln -sf "$llvm/$name" "$out/toolchain/bin/$name"; done
cat > "$out/toolchain/bin/llvm-mc" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
for arg in "$@"; do
 case "$arg" in *.s) [[ ! -f $arg ]] || cp "$arg" "$MEH_CAPTURE_DIR/assembly.s";; esac
done
exec /opt/homebrew/opt/llvm/bin/llvm-mc "$@"
WRAPPER
chmod +x "$out/toolchain/bin/llvm-mc"
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 75000000 < 3000000000 )) || exit 1
shasum -a 256 "$baseline" "$candidate" "$base/assembly.sh" "$out/toolchain/bin/llvm-mc" "$llvm/llvm-mc" > "$out/inputs.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_CACHE_DIR=$out/cache TMPDIR=$out/tmp MEH_LLVM_PREFIX=$out/toolchain MEH_BACKEND_OBJECT_ONLY=1
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_PROFILE MEH_TRACE_PHASES
while IFS=$'\t' read -r label fixture pipeline policy debug; do
 export MEH_ARM64_PIPELINE=$pipeline
 for role in baseline candidate; do
  compiler=$baseline; [[ $role != candidate ]] || compiler=$candidate
  cell=$out/$label-$role
  mkdir -p "$cell"
  export MEH_CAPTURE_DIR=$cell
  case "$debug" in
   yes) set -- --debug-info;;
   address|thread) set -- --sanitize="$debug";;
   cortex-a76) set -- --cpu cortex-a76;;
   *) set --;;
  esac
  shasum -a 256 "$main/$fixture" > "$cell/source.sha256"
  if ! gtimeout -k 5 90 "$compiler" build "$main/$fixture" --stdlib "$main/stdlib" --runtime full -O "$policy" --force -o "$out/program.o" "$@" > "$cell/build.log" 2>&1; then
   cat "$cell/build.log" >&2; exit 1
  fi
  [[ -s $cell/assembly.s ]] || exit 1
  shasum -a 256 "$cell/assembly.s" > "$cell/assembly.sha256"
 done
 cmp "$out/$label-baseline/assembly.s" "$out/$label-candidate/assembly.s" || exit 1
 printf '%s: identical assembly\n' "$label"
done <<'ROWS'
allocation	tests/toolchain/fixtures/arm64_machine_allocation.meh	neon	balanced	no
compaction	tests/toolchain/fixtures/arm64_machine_pipeline.meh	stack	balanced	no
deferred-return	bench/darwin-arm64/defer_return.meh	neon	balanced	no
cancellation	bench/darwin-arm64/coroutine_cancellation.meh	neon	balanced	no
size	tests/toolchain/fixtures/arm64_machine_allocation.meh	neon	size	no
none	tests/toolchain/fixtures/arm64_machine_allocation.meh	neon	none	no
dwarf	tests/toolchain/fixtures/darwin_arm64_debug_info/main.meh	neon	balanced	yes
callables	bench/darwin-arm64/function_values.meh	neon	balanced	no
callable-fields	bench/darwin-arm64/defer_function_field_initializers.meh	neon	balanced	no
callable-interface	bench/darwin-arm64/defer_generic_function_value_interface_receiver.meh	neon	balanced	no
shared-generic	bench/darwin-arm64/generic_argument_inferred_shared_sync/main.meh	neon	balanced	no
nullable	bench/darwin-arm64/defer_nullable_class_cells.meh	neon	balanced	no
asan	bench/darwin-arm64/defer_return.meh	neon	balanced	address
tsan	bench/darwin-arm64/defer_return.meh	neon	balanced	thread
a76	tests/toolchain/fixtures/arm64_machine_allocation.meh	neon	balanced	cortex-a76
ROWS
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
touch "$out/DONE"
