#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/scope-pop-production-check
out="$work/fixpoint"
mkdir "$out"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES
export MEH_ARM64_PIPELINE=neon MEH_ARM64_CORO_ARGS=inline-five MEH_CACHE_DIR="$out/cache"
snapshot() { (cd "$root"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
snapshot > "$out/sources.sha256"
cp /tmp/meh-codegen-overhaul/worker-start-gate/fixpoint/third "$out/first"
builder="$out/first"
timeout_bin=$(command -v gtimeout || command -v timeout)
for generation in second third; do
 echo "building $generation"
 if ! "$timeout_bin" -k 5 600 "$builder" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/$generation" > "$out/$generation.log" 2>&1; then cat "$out/$generation.log" >&2; exit 1; fi
 builder="$out/$generation"
 "$builder" version > "$out/$generation.version"
done
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$root/scripts/selfhost-lib.sh"
selfhost_compare "$out/second" "$out/third" "$out"
selfhost_hash "$out/third" "$out" > "$out/normalised.sha256"
shasum -a 256 "$out/first" "$out/second" "$out/third" > "$out/programs.sha256"
snapshot > "$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
echo 'three-generation native fixpoint passed; source guard matched' > "$out/DONE"
