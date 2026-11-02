#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-arm64-resume-20261020/bloat-review/verbose-runtime-oracle
log=/var/folders/5z/y3j28hyn6hv01p399x9lwmp00000gn/T/meh-darwin-arm64-bench.ptiYMH/verbose.out
producer=/tmp/meh-arm64-resume-20261020/bloat-review/main-compact-rollback/selfhost/stages/third
wrapper=/tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh
cd "$root"
[[ ! -e $out/DONE ]] || { echo 'verification exists' >&2; exit 1; }
git diff --quiet -- mehc stdlib scripts || { echo 'compiler inputs changed' >&2; exit 1; }
git rev-parse HEAD HEAD:mehc HEAD:stdlib HEAD:scripts > "$out/revision-and-core-trees"
git status --short > "$out/status-before"
shasum -a 256 "$0" "$producer" "$wrapper" "$log" bench/darwin-arm64/runner/checks/07_values_calls.sh bench/darwin-arm64/runner/checks/06_maps_floats.sh bench/darwin-arm64/constant_branches/main.meh > "$out/inputs.sha256"
source bench/darwin-arm64/runner/checks/07_values_calls.sh
cp "$log" "$out/cold-runtime.log"
awk '$1=="BUILD" && index($2,"/runtime-static/") && $NF=="compiling"{dep=1} !dep{print} $1=="BUILD" && index($2,"/runtime-static/") && $NF=="linked"{dep=0}' "$log" > "$out/programme-only.log"
for tool in opt llc; do
 cp "$log" "$out/client-$tool.log"
 printf '/tools/%s -filetype=obj programme.bc\n' "$tool" >> "$out/client-$tool.log"
done
awk 'index($1,"/llvm-mc")==0' "$log" > "$out/missing-assembler.log"
awk '!($1=="BUILD" && index($2,"/runtime-static/") && $NF=="linked")' "$log" > "$out/unfinished-runtime.log"
printf 'case\tstatus\texpected\n' > "$out/controls.tsv"
for row in cold-runtime:0 programme-only:0 client-opt:1 client-llc:1 missing-assembler:1 unfinished-runtime:1; do
 name=${row%:*}; expected=${row#*:}
 if verbose_direct_programme_tools "$out/$name.log"; then rc=0; else rc=$?; fi
 printf '%s\t%s\t%s\n' "$name" "$rc" "$expected" >> "$out/controls.tsv"
 [[ $rc == "$expected" ]] || { echo "wrong verbose classification: $name" >&2; exit 1; }
done
MEH_VALIDATION_COMPILER="$producer" MEHC="$wrapper" bash bench/darwin-arm64/run.sh check_constant_branches > "$out/check.log" 2>&1 || { tail -n 70 "$out/check.log" >&2; exit 1; }
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
git diff --quiet -- mehc stdlib scripts || { echo 'compiler inputs changed' >&2; exit 1; }
git rev-parse HEAD HEAD:mehc HEAD:stdlib HEAD:scripts > "$out/revision-and-core-trees-after"
cmp "$out/revision-and-core-trees" "$out/revision-and-core-trees-after"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
printf 'Six real-log controls and the existing constant-branch family pass; programme pipeline remains direct while cold static runtime is compiled with LLVM. Compiler sources unchanged.\n' > "$out/DONE"
cat "$out/check.log"
