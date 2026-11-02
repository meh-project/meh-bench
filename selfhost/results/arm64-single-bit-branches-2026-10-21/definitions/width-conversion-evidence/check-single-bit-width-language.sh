#!/usr/bin/env bash
set -euo pipefail
tree=/tmp/meh-arm64-single-bit-branches-20261021
base=/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches
out=$base/width-language
[[ -f $base/CONFIRMED && ! -e $out ]] || exit 1
mkdir "$out"
cd "$tree"
shasum -a 256 -c "$base/selfhost/compiler-inputs.sha256" > "$out/core-check"
shasum -a 256 -c "$base/selfhost/stages.sha256" > "$out/producer-check"
shasum -a 256 "$0" bench/darwin-arm64/local_scalar_local_cache.meh > "$out/inputs.sha256"
if gtimeout -k 5 60 "$base/selfhost/stages/third" check bench/darwin-arm64/local_scalar_local_cache.meh --stdlib "$tree/stdlib" > "$out/check.log" 2>&1; then
 printf '0\n' > "$out/status"
else
 check_rc=$?
 printf '%s\n' "$check_rc" > "$out/status"
 cat "$out/check.log" >&2
 exit "$check_rc"
fi
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-after-check"
printf 'New width/conversion cases pass frontend analysis; this is not backend execution evidence.\n' > "$out/DONE"
cat "$out/check.log"
