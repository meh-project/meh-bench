#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-declared-names
out=$main/.bench-work/evidence/arm64-declared-names
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 150000000 < 3000000000 )) || exit 1
cat > "$out/compiler-wrapper" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
producer=/Users/orb/src/meh/.bench-work/evidence/arm64-frame-exits/selfhost/stages/third
case ${1:-} in build|run|test) exec "$producer" "$@" --static-runtime --static-stdlib;; esac
exec "$producer" "$@"
WRAPPER
chmod +x "$out/compiler-wrapper"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$out/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
shasum -a 256 "$0" "$out/compiler-wrapper" "$root/mehc/arm64_backend.meh" "$root/mehc/arm64_declared_names.meh" "$root/tests/toolchain/class_constructor_test.sh" "$root/tests/toolchain/fixtures/arm64_class_lookup_unit.meh" "$main/.bench-work/evidence/arm64-frame-exits/selfhost/stages/third" > "$out/helper-inputs.sha256"
bash "$root/tests/toolchain/class_constructor_test.sh" "$out/compiler-wrapper" "$root/stdlib" > "$out/helper-checks.log" 2>&1
shasum -a 256 -c "$out/helper-inputs.sha256" > "$out/helper-inputs-after"
touch "$out/HELPERS-DONE"
