#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-declared-names
out=$main/.bench-work/evidence/arm64-declared-names
seed=$main/.bench-work/evidence/arm64-frame-exits/selfhost/stages/third
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 200000000 < 3000000000 )) || exit 1
mkdir -p "$out/tmp"
cd "$root"
git diff --binary > "$out/source.patch"
git ls-files -z mehc stdlib scripts | xargs -0 shasum -a 256 > "$out/sources.sha256"
git rev-parse HEAD > "$out/revision"
shasum -a 256 "$out/build.sh" "$seed" > "$out/inputs.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/build-cache TMPDIR=$out/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_BACKEND_OBJECT_ONLY
gtimeout -k 5 180 "$seed" build "$root/mehc" --stdlib "$root/stdlib" --static-runtime --static-stdlib --force -O2 --cpu generic --strip=never -o "$out/mehc" > "$out/build.log" 2>&1
"$out/mehc" check "$main/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$out/frontend.log" 2>&1
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
shasum -a 256 -c "$out/sources.sha256" > "$out/sources-after"
shasum -a 256 "$out/mehc" > "$out/producer.sha256"
touch "$out/BUILD-DONE"
