#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
root=$main/.bench-work/worktrees/arm64-string-result-accumulators
base=$main/.bench-work/evidence/arm64-string-result-accumulators
out=$base/policies
producer=$base/selfhost/stages/third
[[ -f $base/extra-checks/DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 )) || exit 1
mkdir -p "$out/tmp"
export TMPDIR=$out/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_TEST_STDLIB=$root/stdlib MEH_TUPLE_SANITIZERS=none
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_CORO_STATS MEH_STACK_SIZE MEH_STACK_LIMIT
cat > "$out/compiler" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
producer=/Users/orb/src/meh/.bench-work/evidence/arm64-string-result-accumulators/selfhost/stages/third
stdlib=/Users/orb/src/meh/.bench-work/worktrees/arm64-string-result-accumulators/stdlib
case ${1:-} in build|run|test) exec "$producer" "$@" --stdlib "$stdlib" --static-runtime --static-stdlib;; esac
exec "$producer" "$@"
WRAPPER
chmod +x "$out/compiler"
(cd "$main"; git ls-files -z mehc stdlib scripts bench/darwin-arm64 tests/toolchain | xargs -0 shasum -a 256) > "$out/inputs-source.sha256"
shasum -a 256 "$0" "$out/compiler" "$producer" > "$out/inputs-tools.sha256"
MEHC=$out/compiler bash "$main/bench/darwin-arm64/run.sh" \
 check_string_accumulators check_string_zero_values check_string_local_lifetimes \
 check_string_parameter_lifetimes check_string_temporary_lifetimes check_string_length_lifetimes \
 check_string_operator_lifetimes check_typed_local_shadowing check_manual_string_globals \
 check_manual_managed_tuple_results check_borrowed_managed_tuple_results \
 check_driver_manual_borrowed_tuple_results > "$out/existing-families.log" 2>&1
printf 'string accumulators ok\n' > "$out/expected.stdout"
printf 'string accumulators stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected.stderr"
export MEH_CACHE_DIR=$out/cache
while IFS=$'\t' read -r label mode special; do
 flags=(-O "$mode")
 case "$special" in
  dwarf) flags+=(--debug-info);;
  address|undefined|thread) flags+=(--sanitize="$special");;
  cortex-a76) flags+=(--cpu cortex-a76);;
 esac
 binary=$out/$label
 if ! gtimeout -k 5 180 "$producer" build "$main/bench/darwin-arm64/string_accumulators.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib --force "${flags[@]}" -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log"; exit 1; fi
 if ! MEH_LEAK=1 gtimeout -k 5 45 "$binary" > "$binary.stdout" 2> "$binary.stderr"; then cat "$binary.stdout" "$binary.stderr"; exit 1; fi
 cmp "$out/expected.stdout" "$binary.stdout"
 cmp "$out/expected.stderr" "$binary.stderr"
 printf '%s: accumulator return semantics and zero leaks pass\n' "$label"
done <<'ROWS'
none	none	no
dwarf	debug	dwarf
size	size	no
asan	balanced	address
ubsan	balanced	undefined
tsan	balanced	thread
a76	balanced	cortex-a76
ROWS
(cd "$main"; shasum -a 256 -c "$out/inputs-source.sha256") > "$out/sources-after"
shasum -a 256 -c "$out/inputs-tools.sha256" > "$out/tools-after"
printf 'Existing string/manual/borrow/typed-shadow families pass direct/LLVM; native none/debug-DWARF/size/ASan/UBSan/TSan/A76 accumulator table passes exact output and zero leaks. No new permanent runner.\n' > "$out/DONE"
