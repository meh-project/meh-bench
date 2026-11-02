#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-declared-names
base=$main/.bench-work/evidence/arm64-declared-names
[[ -f $base/BUILD-DONE && -f $base/HELPERS-DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 150000000 < 3000000000 )) || exit 1
cat > "$base/candidate-wrapper" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
producer=/Users/orb/src/meh/.bench-work/evidence/arm64-declared-names/mehc
case ${1:-} in build|run|test) exec "$producer" "$@" --static-runtime --static-stdlib;; esac
exec "$producer" "$@"
WRAPPER
chmod +x "$base/candidate-wrapper"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
shasum -a 256 "$0" "$base/candidate-wrapper" "$base/mehc" "$root/mehc/arm64_backend.meh" "$root/mehc/arm64_declared_names.meh" "$root/tests/toolchain/class_constructor_test.sh" "$root/tests/toolchain/fixtures/arm64_class_lookup_unit.meh" > "$base/candidate-check-inputs.sha256"
bash "$root/tests/toolchain/class_constructor_test.sh" "$base/candidate-wrapper" "$root/stdlib" > "$base/candidate-checks.log" 2>&1
shasum -a 256 -c "$base/candidate-check-inputs.sha256" > "$base/candidate-check-inputs-after"
touch "$base/CANDIDATE-CHECK-DONE"
