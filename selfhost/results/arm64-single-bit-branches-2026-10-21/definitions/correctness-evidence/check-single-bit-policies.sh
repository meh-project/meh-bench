#!/usr/bin/env bash
set -euo pipefail
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/single-bit-branches
tree=/tmp/meh-arm64-single-bit-branches-20261021
out=$work/policies
[[ -f $work/focused-v1/DONE && ! -e $out ]] || { echo 'focused check incomplete or output exists' >&2; exit 1; }
mkdir "$out"
cd "$tree"
compiler=$work/build/mehc
predecessor=$base/zero-branches/selfhost/stages/third
fixture=$tree/bench/darwin-arm64/local_scalar_local_cache.meh
nm=$(sh scripts/llvm-tool.sh llvm-nm)
objdump=$(sh scripts/llvm-tool.sh llvm-objdump)
size_tool=$(sh scripts/llvm-tool.sh llvm-size)
source "$tree/bench/darwin-arm64/runner/checks/08_numeric_codegen.sh"
shasum -a 256 "$0" "$compiler" "$predecessor" "$fixture" "$nm" "$objdump" "$size_tool" > "$out/inputs.sha256"
shasum -a 256 -c "$work/focused-v1/test-inputs.sha256" > "$out/source-before-check"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
printf 'Object-only policy/feature controls on existing fixture; runtime semantics already checked on direct and LLVM. No performance claims. Generic default; Cortex-A76 functional assembly only. Object sizes are not linked-programme sizes.\n' > "$out/policy"
printf 'case\tsingle_bit_branch_expected\tobject_bytes\ttext_bytes\n' > "$out/summary.tsv"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_PROFILE_OUTPUT MEH_LEAK
for row in predecessor balanced size none debug undefined debug-info a76 legacy; do
 cell=$out/$row
 mkdir "$cell"
 builder=$compiler
 enabled=yes
 pipeline=neon
 flags=(-Obalanced --cpu generic)
 case $row in
  predecessor) builder=$predecessor; enabled=no ;;
  size) flags=(-Osize --cpu generic) ;;
  none|debug) flags=(-O "$row" --cpu generic); enabled=no ;;
  undefined) flags+=(--sanitize=undefined); enabled=no ;;
  debug-info) flags+=(--debug-info); enabled=no ;;
  a76) flags=(-Obalanced --cpu cortex-a76) ;;
  legacy) pipeline=legacy; enabled=no ;;
 esac
 if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_ARM64_PIPELINE="$pipeline" MEH_CACHE_DIR="$out/cache" \
  gtimeout -k 5 60 "$builder" build "$fixture" --stdlib "$tree/stdlib" "${flags[@]}" --force -o "$out/code.o" > "$cell/build.log" 2>&1; then
  cat "$cell/build.log" >&2; exit 1
 fi
 cp "$out/code.o" "$cell/code.o"
 "$nm" -n -g --defined-only "$cell/code.o" > "$cell/symbols"
 "$objdump" -dr "$cell/code.o" > "$cell/disassembly"
 "$size_tool" -A "$cell/code.o" > "$cell/sections"
 for name in maskWidths maskHighSigned maskEffects maskExpression maskDynamicFallback maskMultipleFallback maskZeroFallback; do
  slice_object_symbol "$cell/symbols" "$name" "$cell/disassembly" "$cell/$name.disassembly"
  expected=$enabled
  if [[ $name == maskDynamicFallback || $name == maskMultipleFallback || $name == maskZeroFallback ]]; then expected=no; fi
  if grep -Eq '[[:space:]]tbn?z[[:space:]]' "$cell/$name.disassembly"; then actual=yes; else actual=no; fi
  [[ $actual == "$expected" ]] || { printf 'wrong single-bit-branch policy %s/%s: %s expected%s\n' "$row" "$name" "$actual" "$expected" >&2; exit 1; }
 done
 text_bytes=$(awk '$1=="__text" {n++;bytes=$2} END{if(n!=1)exit 1; print bytes}' "$cell/sections")
 printf '%s\t%s\t%s\t%s\n' "$row" "$enabled" "$(stat -f %z "$cell/code.o")" "$text_bytes" >> "$out/summary.tsv"
 printf '%s object policy passed\n' "$row"
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
shasum -a 256 -c "$work/focused-v1/test-inputs.sha256" > "$out/source-after-check"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { echo 'revision changed' >&2; exit 1; }
printf 'All nine existing-fixture object controls and closing guards passed; no new test entrypoint. Cortex-A76 is assembly-only evidence, not a hardware performance claim.\n' > "$out/DONE"
cat "$out/summary.tsv"
