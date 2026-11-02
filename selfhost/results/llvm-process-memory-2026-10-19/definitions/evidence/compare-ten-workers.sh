#!/usr/bin/env bash
set -euo pipefail
base=/tmp/meh-arm64-resume-20261019
probe=$base/llvm-memory-probe
builders=$base/llvm-ir-fragments/validation/bin
[[ -f $base/llvm-ir-fragments/validation/controls-resumed/REMAINING-VALIDATED ]]
[[ -f $base/llvm-ir-fragments/validation/native-structure-tail/DONE ]]
[[ ! -e $probe/ten-workers-before && ! -e $probe/ten-workers-after ]]
shasum -a 256 "$0" "$probe/profile.sh" > "$probe/ten-workers-driver.sha256"
bash "$probe/profile.sh" "$builders/predecessor" "$probe/ten-workers-before" 10
bash "$probe/profile.sh" "$builders/mehc" "$probe/ten-workers-after" 10
export SELFHOST_SCRIPTS_DIR=/Users/orb/src/meh/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
for variant in before after; do
 dir=$probe/ten-workers-$variant
 printf '%s  %s\n' "$(selfhost_hash "$dir/mehc" "$dir")" "$variant" >> "$probe/ten-workers-output-content.sha256"
done
selfhost_compare "$probe/ten-workers-before/mehc" "$probe/ten-workers-after/mehc" "$probe" > "$probe/ten-workers-content-check" 2>&1
shasum -a 256 -c "$probe/ten-workers-driver.sha256" > "$probe/ten-workers-driver-check"
printf 'both full LLVM builds and normalised output identity passed; diagnostic sampled process components, not a throughput comparison\n' > "$probe/TEN-WORKERS-DONE"
