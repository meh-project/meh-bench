#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/builder-runner-validation
mkdir "$out"
ln -s /tmp/meh-codegen-overhaul/complete-builder-comparison-v2/cache-baseline "$out/cache"
awk 'index($0,"runtime_hashes() {")==1 {copy=1}
 index($0,"build() {")==1 {exit}
 copy' "$root/bench/selfhost/compare-builders.sh" > "$out/hash-function.sh"
. "$out/hash-function.sh"
ar_tool=/usr/bin/ar
runtime_hashes "$out/apple" > "$out/apple.hashes"
ar_tool=$(command -v llvm-ar)
runtime_hashes "$out/llvm" > "$out/llvm.hashes"
cmp "$out/apple.hashes" "$out/llvm.hashes"
[[ $(wc -l < "$out/llvm.hashes") -eq 10 ]]
for sample in 0 08 101; do
 status=0
 bash "$root/bench/selfhost/compare-builders.sh" \
  /tmp/meh-codegen-overhaul/c-call-load-mehc \
  /tmp/meh-codegen-overhaul/current-fixpoint/third \
  "$out/must-not-create-$sample" "$sample" > "$out/invalid-$sample.log" 2>&1 || status=$?
 [[ $status == 2 && ! -e "$out/must-not-create-$sample" ]]
done
bash -n "$root/bench/selfhost/compare-builders.sh"
printf 'Apple and LLVM archive readers produce identical hashes for all ten runtime objects; invalid sample counts rejected; Bash syntax passes\n' > "$out/DONE"
