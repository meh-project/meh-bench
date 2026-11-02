#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-scanner-snapshot
base=$main/.bench-work/evidence/arm64-scanner-snapshot
producer=$main/.bench-work/evidence/arm64-declared-names/mehc
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/test-cache
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_BACKEND_OBJECT_ONLY
cd "$root"
git diff --binary > "$base/source.patch"
git ls-files -z mehc stdlib scripts tests/toolchain/textpkg.meh | xargs -0 shasum -a 256 > "$base/sources.sha256"
shasum -a 256 "$producer" "$base/check.sh" > "$base/check-inputs.sha256"
for backend in direct llvm; do
  selector=$backend
  if [[ $backend == direct ]]; then selector=; fi
  if ! MEH_BACKEND=$selector gtimeout -k 5 180 "$producer" test "$root/tests/toolchain/textpkg.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib --workers 1 -o "$base/text-$backend" --force > "$base/text-$backend.log" 2>&1; then
    cat "$base/text-$backend.log"
    exit 1
  fi
done
shasum -a 256 -c "$base/check-inputs.sha256" > "$base/check-inputs-after"
shasum -a 256 -c "$base/sources.sha256" > "$base/sources-after"
touch "$base/CHECK-DONE"
