#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-runtime-cache-ceiling
out=$base/profile
screen=$base/screen
observer=$root/.bench-work/evidence/arm64-fresh-concat/memory/tool/observe
[[ -f $base/SCREEN-DONE && ! -e $out && ! -e $screen/cache ]]
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 ))
mkdir "$out"
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp MEH_CACHE_DIR=$screen/cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_MEMORY_STATS MEH_LLVM_PREFIX CXX MEH_RUNTIME_CACHE_CEILING
shasum -a 256 "$0" "$observer" "$base/mehc" "$root/bench/selfhost/phase-summary.awk" > "$out/inputs.sha256"
SELFHOST_SCRIPTS_DIR=$root/scripts
source "$root/scripts/selfhost-lib.sh"
for role in baseline candidate; do
 cell=$out/$role; mkdir "$cell"
 mv "$screen/cache-$role" "$screen/cache"
 trap 'status=$?; if [[ -d $screen/cache ]]; then mv "$screen/cache" "$screen/cache-$role"; fi; exit "$status"' EXIT
 ceiling=0; [[ $role != candidate ]] || ceiling=1
 MEH_RUNTIME_CACHE_CEILING=$ceiling MEH_TRACE_PHASES=1 gtimeout -k 5 120 "$observer" "$cell/kernel-peak.tsv" "$cell/kernel-rss.tsv" -- "$base/mehc" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$cell/output" > "$cell/build.stdout" 2> "$cell/build.stderr"
 [[ $(selfhost_hash "$cell/output" "$cell") == $(cat "$screen/golden.sha256") ]]
 awk -v format=numeric -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.tsv"
 awk -f "$root/bench/selfhost/phase-summary.awk" "$cell/build.stderr" > "$cell/phases.txt"
 bash "$root/scripts/runtime-object-hashes.sh" "$screen/cache" "$(cat "$screen/archive-tool")" "$cell/runtime-after"
 cmp "$screen/cold-1-$role.runtime-sha256" "$cell/runtime-after.runtime-sha256"
 mv "$screen/cache" "$screen/cache-$role"
 trap - EXIT
done
(cd "$root"; shasum -a 256 -c "$screen/sources.sha256") > "$out/sources-after"
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
touch "$out/DONE"
