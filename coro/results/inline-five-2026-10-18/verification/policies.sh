#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
sdk=/tmp/meh-codegen-overhaul/raw5-install
out=/tmp/meh-codegen-overhaul/raw5-current/policies
if [[ ${RESUME_DEBUG:-0} != 1 ]]; then mkdir "$out"; fi
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_CORO_STATS
export MEH_CACHE_DIR="$out/cache"
for policy in none size debug; do
	if [[ ${RESUME_DEBUG:-0} == 1 && $policy != debug ]]; then continue; fi
 flags=(-O "$policy")
 if [[ $policy == debug ]]; then flags=(-O debug --debug-info); fi
 if ! "$sdk/bin/mehc" build "$root/tests/toolchain/fixtures/arm64_coroutine_nested_arguments.meh" --stdlib "$sdk/stdlib" \
  --runtime full --static-runtime --static-stdlib --force "${flags[@]}" -o "$out/$policy" > "$out/$policy.build.log" 2>&1; then cat "$out/$policy.build.log" >&2; exit 1; fi
 if ! MEHPROCS=2 MEH_ARENA_SIZE=1280 MEH_CORO_SECRECY=clear MEH_LEAK=1 gtimeout -k 5 45 "$out/$policy" > "$out/$policy.stdout" 2> "$out/$policy.stderr"; then cat "$out/$policy.stdout" "$out/$policy.stderr" >&2; exit 1; fi
 rg -qx 'nested five arguments ok' "$out/$policy.stdout"
 rg -qx 'meh leak report: 0 object\(s\) never freed \(0 bytes total\)' "$out/$policy.stderr"
done
status=0
MEH_ARM64_CORO_ARGS=invalid "$sdk/bin/mehc" build "$root/tests/toolchain/fixtures/arm64_coroutine_nested_arguments.meh" \
 --stdlib "$sdk/stdlib" --runtime full --static-runtime --static-stdlib --force -o "$out/invalid" > "$out/invalid.log" 2>&1 || status=$?
[[ $status != 0 ]]
rg -q 'unknown MEH_ARM64_CORO_ARGS' "$out/invalid.log"
MEH_BACKEND=llvm MEH_ARM64_CORO_ARGS=invalid "$sdk/bin/mehc" build "$root/tests/toolchain/fixtures/arm64_coroutine_nested_arguments.meh" \
 --stdlib "$sdk/stdlib" --runtime full --static-runtime --static-stdlib --force -o "$out/llvm" > "$out/llvm.build.log" 2>&1
MEHPROCS=2 gtimeout -k 5 45 "$out/llvm" > "$out/llvm.stdout" 2> "$out/llvm.stderr"
rg -qx 'nested five arguments ok' "$out/llvm.stdout"
[[ ! -s $out/llvm.stderr ]]
printf 'none/size/debug nested-spawn policies passed with zero leaks; invalid direct selector rejected and ignored by LLVM\n' > "$out/DONE"
