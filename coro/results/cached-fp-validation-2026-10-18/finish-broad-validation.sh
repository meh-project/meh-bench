#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/coro-loop-cache
out="$work/broad-validation"

snapshot() { (cd "$root"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done); }
bash "$work/measure-broad.sh"
mkdir "$out/checks"
run_step() {
 local name=$1; shift
 echo "$name: started"
 if ! "$@" > "$out/checks/$name.log" 2>&1; then cat "$out/checks/$name.log" >&2; return 1; fi
 echo "$name: passed"; echo passed > "$out/checks/$name.PASS"
}
compiler="$out/builders/candidate"
for name in arm64_machine arm64_machine_allocation darwin_arm64_coroutine_leaf_allocation darwin_arm64_coroutine_arguments darwin_arm64_neon darwin_arm64_dynlib_arguments darwin_arm64_c_extern_tuple_records darwin_arm64_interface_tuple_coroutines darwin_arm64_debug_info darwin_arm64_asan darwin_arm64_ubsan; do
 run_step "$name" bash "$root/tests/toolchain/${name}_test.sh" "$compiler" "$root/stdlib"
done
snapshot > "$out/root-after.sha256"
cmp "$out/root-before.sha256" "$out/root-after.sha256"
(cd "$work"; shasum -a 256 -c source-inplace.sha256) > "$out/private-source-validation-after"
shasum -a 256 -c "$out/builders.sha256" > "$out/builder-validation"
echo complete > "$out/DONE"
