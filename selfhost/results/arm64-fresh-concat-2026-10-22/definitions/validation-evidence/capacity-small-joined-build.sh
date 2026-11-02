#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-fresh-concat
out=$base/capacity-small-joined
[[ -f $base/extra-checks/DONE && ! -e $out/BUILT ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 )) || exit 1
export TMPDIR=$out/tmp MEH_CACHE_DIR=$base/capacity-small/cache MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_LLVM_PREFIX
shasum -a 256 "$base/capacity-small-joined-build.sh" "$out/fixture.meh" "$base/compiler-pairs/builders/baseline" "$base/selfhost/stages/third" "$main/stdlib/runtime/strings.meh" "$main/stdlib/runtime/alloc.meh" > "$out/inputs.sha256"
for role in baseline candidate; do
 producer=$base/compiler-pairs/builders/baseline
 [[ $role != candidate ]] || producer=$base/selfhost/stages/third
 if ! gtimeout -k 5 180 "$producer" build "$out/fixture.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --strip=never --force -o "$out/$role" > "$out/$role.build.log" 2>&1; then cat "$out/$role.build.log"; exit 1; fi
 if ! MEH_LEAK=1 gtimeout -k 5 30 "$out/$role" > "$out/$role.stdout" 2> "$out/$role.stderr"; then cat "$out/$role.stdout" "$out/$role.stderr"; exit 1; fi
 printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected.stderr"
 cmp "$out/expected.stderr" "$out/$role.stderr"
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
touch "$out/BUILT"
