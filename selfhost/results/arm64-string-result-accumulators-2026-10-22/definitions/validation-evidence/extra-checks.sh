#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh/.bench-work/worktrees/arm64-string-result-accumulators
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-string-result-accumulators
out=$base/extra-checks
producer=$base/selfhost/stages/third
[[ -f $base/selfhost/DONE && -f $base/SEVEN-DONE && ! -e $out/DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 125000000 < 3000000000 )) || exit 1
mkdir -p "$out/tmp"
export TMPDIR=$out/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT MEH_STACK_SIZE MEH_STACK_LIMIT
shasum -a 256 "$0" "$producer" "$main/tests/toolchain/arm64_machine_test.sh" "$main/tests/toolchain/arm64_machine_allocation_test.sh" "$main/tests/concurrency/stack_migration_test.sh" "$main/tests/gzip/stream_short_copy_test.sh" "$main/tests/concurrency/cancel_waiters.meh" "$main/tests/concurrency/scoped_owner_cancel.meh" > "$out/inputs.sha256"
cat > "$out/compiler" <<'WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
producer=/Users/orb/src/meh/.bench-work/evidence/arm64-string-result-accumulators/selfhost/stages/third
case ${1:-} in build|run|test) exec "$producer" "$@" --static-runtime --static-stdlib ;; esac
exec "$producer" "$@"
WRAPPER
chmod +x "$out/compiler"
cp "$base/compiler-pairs/DONE" "$out/initial-seven-pair-gate"
(cd "$root"; git ls-files -z mehc stdlib | xargs -0 shasum -a 256) > "$out/sources.sha256"
(cd "$main"; git ls-files -z tests stdlib ':(exclude)tests/wycheproof/corpus/**' | xargs -0 shasum -a 256) > "$out/main-fixtures.sha256"
bash "$root/tests/toolchain/class_constructor_test.sh" "$out/compiler" "$root/stdlib" > "$out/class-constructor.log" 2>&1
bash "$main/tests/toolchain/darwin_arm64_allocation_test.sh" "$producer" "$root/stdlib" > "$out/emitted-allocation.log" 2>&1
bash "$main/tests/toolchain/darwin_arm64_machine_pipeline_test.sh" "$producer" "$root/stdlib" > "$out/emitted-frames.log" 2>&1
bash "$main/tests/toolchain/arm64_machine_allocation_test.sh" "$producer" "$root/stdlib" > "$out/allocation.log" 2>&1
bash "$main/tests/toolchain/arm64_machine_test.sh" "$producer" "$root/stdlib" > "$out/machine-frames.log" 2>&1
for backend in direct llvm; do
	selector=
	if [[ $backend == llvm ]]; then selector=llvm; fi
	MEH_BACKEND=$selector bash "$main/tests/concurrency/stack_migration_test.sh" "$out/compiler" > "$out/stack-$backend.log" 2>&1
done
bash "$main/tests/gzip/stream_short_copy_test.sh" "$producer" "$root/stdlib" > "$out/gzip.log" 2>&1
printf 'mutex cancellation ok\nwaitgroup cancellation ok\n' > "$out/cancel_waiters.expected"
: > "$out/scoped_owner_cancel.expected"
for backend in direct llvm; do
	selector=
	if [[ $backend == llvm ]]; then selector=llvm; fi
	for fixture in cancel_waiters scoped_owner_cancel; do
		binary=$out/$backend-$fixture
		MEH_BACKEND=$selector MEH_CACHE_DIR=$out/cache-$backend gtimeout -k 5 120 "$producer" build "$main/tests/concurrency/$fixture.meh" \
			--stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib --force -Obalanced -o "$binary" > "$binary.build.log" 2>&1
		for workers in 1 4; do
			MEHPROCS=$workers MEH_ARENA=1 MEH_ARENA_SIZE=1280 gtimeout -k 5 60 "$binary" > "$binary-$workers.stdout" 2> "$binary-$workers.stderr"
			cmp "$out/$fixture.expected" "$binary-$workers.stdout"
			[[ ! -s $binary-$workers.stderr ]] || exit 1
		done
	done
done
(cd "$root"; shasum -a 256 -c "$out/sources.sha256") > "$out/sources-after-check"
(cd "$main"; shasum -a 256 -c "$out/main-fixtures.sha256") > "$out/main-fixtures-after-check"
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
printf 'Fresh existing allocation and machine/frame gates, both-backend debug/none/aggressive stack-migration family, guarded gzip native/LLVM/coroutine controls, and cancellation fixtures under 1/4 workers passed. No new permanent test controller or fixture.\n' > "$out/DONE"
cat "$out/DONE"
