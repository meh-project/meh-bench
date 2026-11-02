#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-field-indexes
base=$main/.bench-work/evidence/arm64-field-indexes
producer=$base/mehc
[[ -f $base/BUILD-DONE && -f $base/UNIT-DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 75000000 < 3000000000 )) || exit 1
cat > "$base/candidate-compiler" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
producer=/Users/orb/src/meh/.bench-work/evidence/arm64-field-indexes/mehc
case ${1:-} in build|run|test) exec "$producer" "$@" --static-runtime --static-stdlib;; esac
exec "$producer" "$@"
WRAPPER
chmod +x "$base/candidate-compiler"
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
cd "$root"
git diff --binary > "$base/final-source.patch"
git ls-files -z mehc stdlib scripts tests/toolchain/class_constructor_test.sh tests/toolchain/fixtures/arm64_class_lookup_unit.meh | xargs -0 shasum -a 256 > "$base/final-sources.sha256"
shasum -a 256 "$base/check-candidate.sh" "$producer" "$base/candidate-compiler" > "$base/candidate-inputs.sha256"
bash "$root/tests/toolchain/class_constructor_test.sh" "$base/candidate-compiler" "$root/stdlib" > "$base/candidate-checks.log" 2>&1
shasum -a 256 -c "$base/final-sources.sha256" > "$base/final-sources-after"
shasum -a 256 -c "$base/candidate-inputs.sha256" > "$base/candidate-inputs-after"
touch "$base/CANDIDATE-CHECK-DONE"
