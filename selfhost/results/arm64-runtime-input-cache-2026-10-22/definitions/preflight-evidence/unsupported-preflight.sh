#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-runtime-input-cache
out=$base/validation
[[ -f $out/DONE && ! -e $out/UNSUPPORTED-DONE ]]
workspace=$(cat "$out/alias-path.txt")
case "$workspace" in /private/tmp/meh-runtime-inputs-*/workspace) ;; *) exit 1 ;; esac
alias_dir=$(dirname "$workspace")
[[ ! -e $alias_dir ]]
mkdir "$alias_dir"
ln -s "$out" "$workspace"
trap 'rm "$workspace"; rmdir "$alias_dir"' EXIT
export MEH_CACHE_DIR=$workspace/cache MEH_MODULE_CACHE=$workspace/modules TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_PROFILE MEH_LEAK MEH_MEMORY_STATS MEH_RUNTIME_CACHE_CEILING
probe=$out/stdlib/runtime/input_probe.meh
cp "$probe" "$out/supported-probe.meh"
printf '// No declarations: exercises analysis-only header validation.\n' > "$out/stdlib/runtime/asm/input_header.h"
ruby - "$probe" <<'RUBY'
p=ARGV.fetch(0);File.write(p,"@use \"asm/input_header.h\"\n"+File.read(p))
RUBY
metadata=$(find "$out/cache/runtime-static" -name inputs.json -type f)
shasum -a 256 "$metadata" > "$out/unsupported-original-metadata.sha256"
shasum -a 256 "$0" "$base/mehc" "$probe" > "$out/unsupported-inputs.sha256"
printf '31\n' > "$out/unsupported.expected"
for state in unsupported-cold unsupported-warm; do
 if ! MEH_TRACE_PHASES=1 gtimeout -k 5 120 "$base/mehc" build "$workspace/main.meh" --stdlib "$workspace/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$workspace/program" > "$out/$state.build.stdout" 2> "$out/$state.build.stderr"; then cat "$out/$state.build.stderr"; exit 1; fi
 gtimeout -k 2 10 "$workspace/program" > "$out/$state.stdout" 2> "$out/$state.stderr"
 cmp "$out/unsupported.expected" "$out/$state.stdout"
 [[ ! -s $out/$state.stderr ]]
 rg -q 'meh_runtime_static.meh analyse' "$out/$state.build.stderr"
 shasum -a 256 -c "$out/unsupported-original-metadata.sha256" > "$out/$state.metadata-after"
done
rg -q 'libmeh_runtime.a: generating LLVM IR' "$out/unsupported-cold.build.stderr" "$out/unsupported-cold.build.stdout"
rg -q 'libmeh_runtime.a: up to date \(cached\)' "$out/unsupported-warm.build.stderr" "$out/unsupported-warm.build.stdout"
shasum -a 256 -c "$out/unsupported-inputs.sha256" > "$out/unsupported-inputs-after"
touch "$out/UNSUPPORTED-DONE"
