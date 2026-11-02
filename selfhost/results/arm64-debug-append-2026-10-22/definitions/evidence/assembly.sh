#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
out=$main/.bench-work/evidence/arm64-debug-append/assembly
baseline=$main/.bench-work/evidence/arm64-cpu-after-encl3/producer/mehc
candidate=$main/.bench-work/evidence/arm64-debug-append/mehc
mkdir -p "$out/toolchain/bin" "$out/tmp"
llvm=/opt/homebrew/opt/llvm/bin
for name in clang clang++ opt llc llvm-strip ld64.lld; do ln -s "$llvm/$name" "$out/toolchain/bin/$name"; done
cat > "$out/toolchain/bin/llvm-mc" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
for arg in "$@"; do
 case "$arg" in *.s)
  if [[ -f $arg ]]; then
   shasum -a 256 "$arg" | awk '{print $1}' > "$MEH_CAPTURE_DIR/assembly.sha256"
   wc -c < "$arg" > "$MEH_CAPTURE_DIR/assembly.bytes"
   cp "$arg" "$MEH_CAPTURE_DIR/assembly.s"
  fi ;;
 esac
done
exec /opt/homebrew/opt/llvm/bin/llvm-mc "$@"
WRAPPER
chmod +x "$out/toolchain/bin/llvm-mc"
shasum -a 256 "$baseline" "$candidate" "$main/.bench-work/evidence/arm64-debug-append/assembly.sh" "$out/toolchain/bin/llvm-mc" "$llvm/llvm-mc" > "$out/inputs.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache TMPDIR=$out/tmp MEH_LLVM_PREFIX=$out/toolchain
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_PROFILE MEH_TRACE_PHASES
for mode in plain debug; do
 for role in baseline candidate; do
  compiler=$baseline; [[ $role != candidate ]] || compiler=$candidate
  cell=$out/$mode-$role
  mkdir "$cell"
  export MEH_CAPTURE_DIR=$cell
  if [[ $mode == plain ]]; then
   "$compiler" build "$main/tests/toolchain/fixtures/darwin_arm64_debug_info/main.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib -O2 --force -o "$out/program" > "$cell/build.log" 2>&1
  else
   "$compiler" build "$main/tests/toolchain/fixtures/darwin_arm64_debug_info/main.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib -O2 --debug-info --force -o "$out/program" > "$cell/build.log" 2>&1
  fi
  gtimeout -k 5 10 "$out/program" > "$cell/stdout" 2> "$cell/stderr"
  printf '7\n' > "$cell/expected.stdout"
  cmp "$cell/expected.stdout" "$cell/stdout"
  [[ ! -s $cell/stderr && -s $cell/assembly.s ]] || exit 1
 done
 cmp "$out/$mode-baseline/assembly.s" "$out/$mode-candidate/assembly.s"
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
touch "$out/DONE"
