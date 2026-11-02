#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=$root/.bench-work/evidence/ennui-mutable-global
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 200000000 < 3000000000 )) || exit 1
cd "$root"
git diff --binary > "$out/source.patch"
git ls-files -z mehc stdlib scripts | xargs -0 shasum -a 256 > "$out/sources.sha256"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_SELFHOST_STATIC=1 MEH_SELFHOST_CPU=generic TMPDIR=$out/tmp
unset MEH_BACKEND MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
export SELFHOST_SCRIPTS_DIR=$root/scripts
source "$root/scripts/selfhost-lib.sh"
selfhost_verify "$root" "$root/.bench-work/evidence/compiler-encl3/compiler/third" "$out/compiler"
shasum -a 256 -c "$out/sources.sha256" > "$out/sources-after"
shasum -a 256 "$out/compiler/first" "$out/compiler/second" "$out/compiler/third" > "$out/compiler.sha256"
touch "$out/SELFHOST-DONE"
