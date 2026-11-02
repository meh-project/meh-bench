#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-runtime-input-cache
[[ -f $base/BUILT && ! -e $base/smoke ]]
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 ))
mkdir "$base/smoke"
out=$base/smoke
export MEH_CACHE_DIR=$out/cache TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_PROFILE MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING
printf 'fn main() { println("runtime input cache ok") }\n' > "$out/main.meh"
printf 'runtime input cache ok\n' > "$out/expected"
shasum -a 256 "$0" "$base/mehc" "$out/main.meh" > "$out/inputs.sha256"
for state in cold warm; do
 if ! MEH_TRACE_PHASES=1 gtimeout -k 5 120 "$base/mehc" build "$out/main.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/program" > "$out/$state.log" 2>&1; then cat "$out/$state.log"; exit 1; fi
 gtimeout -k 2 10 "$out/program" > "$out/$state.stdout" 2> "$out/$state.stderr"
 cmp "$out/expected" "$out/$state.stdout"
 [[ ! -s $out/$state.stderr ]]
done
rg -q 'meh_runtime_static.meh source-load' "$out/cold.log"
if rg -q 'meh_runtime_static.meh (source-load|analyse)' "$out/warm.log"; then
 printf 'warm runtime still entered frontend\n' >&2
 exit 1
fi
rg -q 'libmeh_runtime.a: up to date \(cached\)' "$out/warm.log"
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
touch "$out/DONE"
