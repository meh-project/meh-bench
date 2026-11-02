#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/strings-no-match
base=$main/.bench-work/evidence/strings-no-match
producer=$main/.bench-work/evidence/arm64-cache-assets/mehc
[[ ! -e $base/BASELINE-DONE ]]
[[ $(shasum -a 256 "$producer" | cut -d ' ' -f 1) == d7eada70fb54a80d75abdc128dbedbcc8acef238fc959ee61ed9e7e956f1c45c ]]
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 100000000 < 3000000000 ))
cp "$root/tests/toolchain/strpkg.meh" "$base/baseline.meh"
cp "$root/stdlib/strings/search.meh" "$base/original-search.meh"
shasum -a 256 "$0" "$producer" "$base/baseline.meh" "$base/original-search.meh" > "$base/baseline-inputs.sha256"
(cd "$root"; rg --files mehc stdlib scripts | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$base/baseline-sources.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$base/cache-direct TMPDIR=$base/tmp
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE CXX
if ! gtimeout -k 5 180 "$producer" test "$base/baseline.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced > "$base/baseline-direct.log" 2>&1; then cat "$base/baseline-direct.log"; exit 1; fi
grep -Fxq 'ok testStrpkg (143 checks)' "$base/baseline-direct.log"
(cd "$root"; shasum -a 256 -c "$base/baseline-sources.sha256") > "$base/baseline-sources-after"
shasum -a 256 -c "$base/baseline-inputs.sha256" > "$base/baseline-inputs-after"
touch "$base/BASELINE-DONE"
