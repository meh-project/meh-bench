#!/usr/bin/env bash
set -euo pipefail
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/single-bit-branches
root=/Users/orb/src/meh
tree=/tmp/meh-arm64-single-bit-branches-20261021
baseline=/tmp/meh-arm64-zero-branches-20261020
out=$work/resource-validation
[[ -f $work/profiles/DONE && -f $work/RUNTIME_CONFIRMED && ! -e $out ]] || exit 1
mkdir "$out"
shasum -a 256 "$0" "$base/inventory-single-bit-image-stacks.rb" "$base/observe-single-bit-programme-resources.sh" > "$out/drivers.sha256"
cd "$root"
git rev-parse HEAD > "$out/root-revision"
git status --short > "$out/root-status-before"
git -C "$tree" rev-parse HEAD > "$out/candidate-revision"
git -C "$tree" status --short > "$out/candidate-status-before"
git -C "$baseline" rev-parse HEAD > "$out/baseline-revision"
git -C "$baseline" status --short > "$out/baseline-status-before"
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$out/candidate-before-check"
shasum -a 256 -c "$work/programme-inputs-after.sha256" > "$out/root-before-check"
ruby "$base/inventory-single-bit-image-stacks.rb" --self-test > "$out/parser-controls.log" 2>&1
ruby "$base/inventory-single-bit-image-stacks.rb" > "$out/stack.log" 2>&1
bash "$base/observe-single-bit-programme-resources.sh" > "$out/resources.log" 2>&1
(cd "$tree"; shasum -a 256 -c "$work/focused-v2/current-inputs-after.sha256") > "$out/candidate-after-check"
shasum -a 256 -c "$work/programme-inputs-after.sha256" > "$out/root-after-check"
shasum -a 256 -c "$out/drivers.sha256" > "$out/driver-after-check"
git status --short > "$out/root-status-after"
git -C "$tree" status --short > "$out/candidate-status-after"
git -C "$baseline" status --short > "$out/baseline-status-after"
cmp "$out/root-status-before" "$out/root-status-after"
cmp "$out/candidate-status-before" "$out/candidate-status-after"
cmp "$out/baseline-status-before" "$out/baseline-status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/root-revision")" ]]
[[ $(git -C "$tree" rev-parse HEAD) == "$(cat "$out/candidate-revision")" ]]
[[ $(git -C "$baseline" rev-parse HEAD) == "$(cat "$out/baseline-revision")" ]]
printf 'Existing parser controls, all39 static inventories and all39 separate programme RSS observations with semantic and closing source/producer/tool/image/revision/status checks pass. No compiler build, exact-frame or memory-gain claim.\n' > "$out/DONE"
cat "$out/parser-controls.log" "$out/stack.log"
