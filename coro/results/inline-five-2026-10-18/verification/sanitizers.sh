#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-codegen-overhaul/raw5-current
out="$work/sanitizers"
sdk=/tmp/meh-codegen-overhaul/raw5-install
compiler="$sdk/bin/mehc"
fixture=/Users/orb/src/meh/tests/toolchain/fixtures/arm64_coroutine_arguments.meh
mkdir "$out"
printf 'five arguments ok\n' > "$out/expected"
timeout_bin=$(command -v gtimeout || command -v timeout)
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT MEH_LEAK
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
for sanitizer in address thread; do
 for mode in packed inline-five; do
  binary="$out/$sanitizer-$mode"
  echo "building $sanitizer $mode"
  if ! MEH_ARM64_CORO_ARGS="$mode" "$timeout_bin" -k 5 180 "$compiler" build "$fixture" \
   --stdlib "$sdk/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --sanitize="$sanitizer" --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log" >&2; exit 1; fi
  for procs in 1 4; do
   for tracing in ordinary traced; do
   label="$binary-$procs-$tracing"
   trace=
   if [[ $tracing == traced ]]; then trace="$label.trace"; fi
   echo "checking $sanitizer $mode workers=$procs $tracing"
   if ! MEHPROCS="$procs" MEH_CORO_SECRECY=clear MEH_CORO_TRACE_OUTPUT="$trace" MEH_CORO_TRACE_MAX_EVENTS=20000 "$timeout_bin" -k 5 45 "$binary" > "$label.stdout" 2> "$label.stderr"; then cat "$label.stdout" "$label.stderr" >&2; exit 1; fi
   cmp "$out/expected" "$label.stdout"
   [[ ! -s $label.stderr ]] || { cat "$label.stderr" >&2; exit 1; }
   if [[ -n $trace ]]; then rg -q '^MEHCOROTRACE 3$' "$trace"; fi
   done
  done
 done
done
printf 'all sixteen address/thread-sanitized ordinary/traced fixture runs passed without diagnostics\n' > "$out/DONE"
