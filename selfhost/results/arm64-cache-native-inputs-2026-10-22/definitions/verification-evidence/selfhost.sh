#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-cache-assets
out=$base/selfhost
[[ -f $base/VERIFIED && ! -e $out ]]
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 ))
mkdir -p "$out/tmp"
cd "$root"
git rev-parse HEAD > "$base/selfhost-revision"
git diff -- mehc tests/toolchain/cache_transitive_test.sh tests/toolchain/darwin_arm64_runtime_cache_test.sh > "$base/source.patch"
git ls-files -z mehc stdlib scripts tests/toolchain/cache_transitive_test.sh tests/toolchain/darwin_arm64_runtime_cache_test.sh | xargs -0 shasum -a 256 > "$base/selfhost-sources.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_SELFHOST_STATIC=1 MEH_SELFHOST_CPU=generic TMPDIR=$out/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME_CACHE_CEILING
export SELFHOST_SCRIPTS_DIR=$root/scripts
source "$root/scripts/selfhost-lib.sh"
shasum -a 256 "$0" "$base/mehc" "$root/scripts/selfhost-lib.sh" "$root/scripts/normalise-macho.pl" > "$base/selfhost-inputs.sha256"
selfhost_verify "$root" "$base/mehc" "$out/stages"
shasum -a 256 -c "$base/selfhost-inputs.sha256" > "$base/selfhost-inputs-after"
shasum -a 256 -c "$base/selfhost-sources.sha256" > "$base/selfhost-sources-after"
shasum -a 256 "$out/stages/first" "$out/stages/second" "$out/stages/third" > "$base/selfhost-producers.sha256"
touch "$out/DONE"
