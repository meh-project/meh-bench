#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-fresh-concat
root=$main/.bench-work/worktrees/arm64-fresh-concat
out=$base/emitted
[[ -f $base/candidate-CHECK-DONE ]] || exit 1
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
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache TMPDIR=$out/tmp MEH_LLVM_PREFIX=$out/toolchain MEH_BACKEND_OBJECT_ONLY=1
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_LEAK MEH_PROFILE MEH_TRACE_PHASES
for role in baseline candidate; do
 producer=$main/.bench-work/evidence/arm64-string-result-accumulators/mehc-optimised
 [[ $role != candidate ]] || producer=$base/mehc
 mkdir -p "$out/$role"
 export MEH_CAPTURE_DIR=$out/$role
 gtimeout -k 5 90 "$producer" build "$root/bench/darwin-arm64/string_operator_lifetimes.meh" --stdlib "$root/stdlib" --runtime full -O balanced --force -o "$out/program.o" > "$out/$role/build.log" 2>&1
 [[ -s $out/$role/assembly.s ]] || exit 1
 shasum -a 256 "$producer" "$out/$role/assembly.s" > "$out/$role/inputs.sha256"
done
ruby "$base/check-emitted.rb" "$out" > "$out/check.log"
touch "$out/DONE"
