#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/arena-commit-batch
compiler="$out/install/bin/mehc"
stdlib="$out/install/stdlib"
mkdir "$out/unit-protection"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
for sanitizer in address undefined; do
 for backend in native llvm; do
  selected=''; if [[ $backend == llvm ]]; then selected=llvm; fi
  prefix="$out/unit-protection/$sanitizer-$backend"
  echo "$sanitizer $backend started"
  if ! MEH_BACKEND=$selected MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/unit-protection/cache" gtimeout -k 5 180 "$compiler" build "$out/unit.meh" --stdlib "$stdlib" --runtime full --static-runtime --static-stdlib --debug-info --sanitize="$sanitizer" -Obalanced --force -o "$prefix" > "$prefix.build.log" 2>&1; then cat "$prefix.build.log" >&2; exit 1; fi
  if ! ASAN_OPTIONS=halt_on_error=1:abort_on_error=0 UBSAN_OPTIONS=halt_on_error=1 MEH_LEAK=1 gtimeout -k 5 90 "$prefix" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1; fi
  cmp "$out/unit-native-isolated.stdout" "$prefix.stdout"
  cmp "$out/expected-leaks" "$prefix.stderr"
  echo "$sanitizer $backend passed"
 done
done
echo complete > "$out/unit-protection/DONE"
