#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/raw5-current
sdk=/tmp/meh-codegen-overhaul/raw5-install
out="$work/shared-smoke"
mkdir "$out"
compiler="$sdk/bin/mehc"
timeout_bin=$(command -v gtimeout || command -v timeout)
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_CORO_STATS MEH_PROFILE_OUTPUT
shasum -a 256 "$compiler" "$sdk/lib/"*.dylib > "$out/sdk.sha256"
export MEH_CACHE_DIR="$out/cache"
for fixture in arguments float_arguments nested_arguments; do
 source="$root/tests/toolchain/fixtures/arm64_coroutine_$fixture.meh"
 expected='five arguments ok'
 if [[ $fixture == float_arguments ]]; then expected='floating coroutine edges ok'; fi
 if [[ $fixture == nested_arguments ]]; then expected='nested five arguments ok'; fi
 printf '%s\n' "$expected" > "$out/$fixture.expected"
 if ! "$timeout_bin" -k 5 180 "$compiler" build "$source" --stdlib "$sdk/stdlib" --runtime full --force -o "$out/$fixture" > "$out/$fixture.build.log" 2>&1; then cat "$out/$fixture.build.log" >&2; exit 1; fi
 for procs in 1 4 10; do
  if ! MEHPROCS="$procs" MEH_LEAK=1 MEH_CORO_SECRECY=clear "$timeout_bin" -k 5 45 "$out/$fixture" > "$out/$fixture-$procs.stdout" 2> "$out/$fixture-$procs.stderr"; then cat "$out/$fixture-$procs.stdout" "$out/$fixture-$procs.stderr" >&2; exit 1; fi
  cmp "$out/$fixture.expected" "$out/$fixture-$procs.stdout"
  rg -qx 'meh leak report: 0 object\(s\) never freed \(0 bytes total\)' "$out/$fixture-$procs.stderr"
 done
done
# Compile the same calls with the pre-feature compiler, then link/run against
# the new shared runtime to cover the original packed ABI too.
if ! DYLD_LIBRARY_PATH="$sdk/lib" "$timeout_bin" -k 5 180 /tmp/meh-codegen-overhaul/install-current/bin/mehc-ir-extern-fix build \
 "$root/tests/toolchain/fixtures/arm64_coroutine_arguments.meh" --stdlib "$sdk/stdlib" --runtime full --force -o "$out/old-caller" > "$out/old-caller.build.log" 2>&1; then cat "$out/old-caller.build.log" >&2; exit 1; fi
for procs in 1 4 10; do
 if ! DYLD_LIBRARY_PATH="$sdk/lib" MEHPROCS="$procs" MEH_LEAK=1 MEH_CORO_SECRECY=clear "$timeout_bin" -k 5 45 "$out/old-caller" > "$out/old-caller-$procs.stdout" 2> "$out/old-caller-$procs.stderr"; then cat "$out/old-caller-$procs.stdout" "$out/old-caller-$procs.stderr" >&2; exit 1; fi
 cmp "$out/arguments.expected" "$out/old-caller-$procs.stdout"
 rg -qx 'meh leak report: 0 object\(s\) never freed \(0 bytes total\)' "$out/old-caller-$procs.stderr"
done
shasum -a 256 -c "$out/sdk.sha256" > "$out/sdk-validation"
printf 'nine current shared-runtime runs and three original packed-caller ABI runs passed with zero leaks; SDK identities unchanged\n' > "$out/DONE"
