#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-scanner-snapshot
base=$main/.bench-work/evidence/arm64-scanner-snapshot
producer=$main/.bench-work/evidence/arm64-declared-names/mehc
# The identical two-backend text family peaked below 20 MB of extra disk.
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 75000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/test-cache
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_BACKEND_OBJECT_ONLY
cd "$root"
shasum -a 256 "$producer" "$base/check-baseline.sh" > "$base/baseline-check-inputs.sha256"
shasum -a 256 -c "$base/sources.sha256" > "$base/baseline-sources-before"
for backend in direct llvm; do
 selector=$backend
 if [[ $backend == direct ]]; then selector=; fi
 if ! MEH_BACKEND=$selector gtimeout -k 5 180 "$producer" test "$root/tests/toolchain/textpkg.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib --workers 1 -o "$base/baseline-text-$backend" --force > "$base/baseline-text-$backend.log" 2>&1; then
  cat "$base/baseline-text-$backend.log"; exit 1
 fi
done
shasum -a 256 -c "$base/baseline-check-inputs.sha256" > "$base/baseline-check-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/baseline-sources-after"
touch "$base/BASELINE-CHECK-DONE"
