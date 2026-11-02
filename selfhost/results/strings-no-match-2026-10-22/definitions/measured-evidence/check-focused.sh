#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/strings-no-match
base=$main/.bench-work/evidence/strings-no-match
producer=$main/.bench-work/evidence/arm64-cache-assets/mehc
[[ -f $base/BASELINE-DONE && ! -e $base/FOCUSED-DONE ]]
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 110000000 < 3000000000 ))
ruby "$base/prepare-focused.rb"
(cd "$root"; git diff --check; git diff --binary) > "$base/source.patch"
(cd "$root"; rg --files mehc stdlib scripts tests/toolchain/strpkg.meh | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done) > "$base/focused-sources.sha256"
shasum -a 256 "$0" "$base/prepare-focused.rb" "$producer" "$base/focused.meh" "$base/original-search.meh" > "$base/focused-inputs.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE CXX
for role in direct llvm; do
 backend=
 if [[ $role == llvm ]]; then backend=llvm; fi
 if ! MEH_BACKEND=$backend MEH_CACHE_DIR=$base/cache-$role gtimeout -k 5 180 "$producer" test "$base/focused.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced > "$base/$role.log" 2>&1; then cat "$base/$role.log"; exit 1; fi
 grep -Fxq 'ok testStrpkg (143 checks)' "$base/$role.log"
 grep -Fxq 'ok testNoMatchOracle (9 checks)' "$base/$role.log"
done
(cd "$root"; shasum -a 256 -c "$base/focused-sources.sha256") > "$base/focused-sources-after"
shasum -a 256 -c "$base/focused-inputs.sha256" > "$base/focused-inputs-after"
touch "$base/FOCUSED-DONE"
