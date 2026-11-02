#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-clz-code-index-20261018
compiler="$out/compiler"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_CACHE_DIR="$out/cache-checks"
for mode in stack locals neon llvm; do
 backend=''; pipeline=$mode; if [[ $mode == llvm ]]; then backend=llvm; pipeline=neon; fi
 if ! MEH_BACKEND=$backend MEH_ARM64_PIPELINE=$pipeline "$compiler" build "$out/raw_clz.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/clz-$mode" > "$out/clz-$mode.build.log" 2>&1; then cat "$out/clz-$mode.build.log"; exit 1; fi
 if ! gtimeout -k 5 30 "$out/clz-$mode" > "$out/clz-$mode.stdout" 2> "$out/clz-$mode.stderr"; then cat "$out/clz-$mode.stdout" "$out/clz-$mode.stderr"; exit 1; fi
 printf 'leading zero lanes ok\n' | cmp - "$out/clz-$mode.stdout"
 [[ ! -s $out/clz-$mode.stderr ]]
 echo "$mode passed"
done
