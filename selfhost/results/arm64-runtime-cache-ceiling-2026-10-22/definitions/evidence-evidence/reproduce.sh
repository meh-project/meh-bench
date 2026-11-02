#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-cache-assets
compiler=${1:?compiler required}
role=${2:?role required}
kind=${3:-asm}
out=$base/$role-$kind
[[ ! -e $out ]]
mkdir "$out"
export MEH_CACHE_DIR=$out/cache TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME_CACHE_CEILING MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_MEMORY_STATS
if [[ $kind == asm ]]; then
 directive="@asm darwin/arm64 \"$base/assets/probe.s\""
 asset_path=$base/assets/probe.s
elif [[ $kind == c ]]; then
 directive="@impl c meh_cache_probe \"$base/assets/probe.c\""
 asset_path=$base/assets/probe.c
else exit 2; fi
cat > "$base/project/main.meh" <<MEH
$directive
extern fn meh_cache_probe() int64
fn main() { println(meh_cache_probe()) }
MEH
asset() {
 if [[ $kind == c ]]; then
  printf 'long long meh_cache_probe(void) { return %s; }\n' "$1" > "$asset_path"
 else
  cat > "$asset_path" <<ASM
.text
.globl _meh_cache_probe
.p2align 2
_meh_cache_probe:
 mov x0, #$1
 ret
ASM
 fi
}
asset 17
for state in cold warm changed; do
 [[ $state != changed ]] || asset 23
 shasum -a 256 "$base/project/main.meh" "$asset_path" "$compiler" "$base/reproduce.sh" > "$out/$state.inputs.sha256"
 if ! gtimeout -k 5 120 "$compiler" build "$base/project/main.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced -o "$out/program" > "$out/$state.build.log" 2>&1; then cat "$out/$state.build.log"; exit 1; fi
 gtimeout -k 2 10 "$out/program" > "$out/$state.stdout" 2> "$out/$state.stderr"
 [[ ! -s $out/$state.stderr ]]
 shasum -a 256 -c "$out/$state.inputs.sha256" > "$out/$state.inputs-after"
 cp "$asset_path" "$out/$state.probe.$kind"
 expected=17
 [[ $state != changed ]] || expected=23
 printf '%s\n' "$expected" > "$out/$state.expected"
 if ! cmp "$out/$state.expected" "$out/$state.stdout"; then
  printf '%s: expected %s, observed %s\n' "$state" "$expected" "$(cat "$out/$state.stdout")" > "$out/FAILURE"
  cat "$out/FAILURE"
  exit 1
 fi
 if [[ $state == warm ]]; then rg -q 'up to date \(cached\)' "$out/$state.build.log"; fi
done
touch "$out/DONE"
