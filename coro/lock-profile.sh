#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Instrument only a private runtime copy. Results are diagnostics.
set -euo pipefail
[[ $# == 3 || $# == 4 ]] || { echo "usage: $0 COMPILER STDLIB NEW_OUTPUT_DIRECTORY [RUNTIME_DIR]" >&2; exit 2; }
compiler=$1; stdlib=$2; out=$3; runtime_dir=${4:-$root/runtime}
[[ $(uname -sm) == 'Darwin arm64' ]] || { echo 'requires Darwin/arm64' >&2; exit 2; }
[[ -x $compiler && -d $stdlib && -d $runtime_dir ]]
mkdir "$out"
out=$(CDPATH= cd -- "$out" && pwd)
cc="${CC:-$(command -v clang || command -v cc || true)}"
[[ -n $cc ]] || { echo 'clang or cc is required' >&2; exit 2; }
timeout_bin=$(command -v gtimeout || command -v timeout)
[[ -n $timeout_bin ]] || { echo 'gtimeout or timeout is required' >&2; exit 2; }
shasum -a 256 "$compiler" "$MEH_BENCH_ROOT/coro/lock-profile.sh" "$MEH_BENCH_ROOT/coro/lock-summary.awk" \
	"$MEH_BENCH_ROOT/coro/native/lock_probe.c" "$MEH_BENCH_ROOT/coro/native/lock_probe_test.c" > "$out/tools.sha256"
git -C "$MEH_BENCH_ROOT" rev-parse HEAD >"$out/benchmark-revision"
git -C "$root" rev-parse HEAD > "$out/source-revision"
"$compiler" version > "$out/compiler.version"
"$cc" --version > "$out/native-compiler.version"
# Prove concurrent accounting and sampled acquire/release pairing first.
"$cc" -std=c11 -O2 -Wall -Wextra -Werror -pthread \
	"$MEH_BENCH_ROOT/coro/native/lock_probe.c" "$MEH_BENCH_ROOT/coro/native/lock_probe_test.c" -o "$out/probe-test" \
	> "$out/probe-build.log" 2>&1 || { cat "$out/probe-build.log" >&2; exit 1; }
MEH_CORO_LOCK_PROFILE_RATE=1 "$timeout_bin" -k 5 30 "$out/probe-test" > "$out/probe-test.stdout" 2> "$out/probe-test.stderr" \
	|| { cat "$out/probe-test.stderr" >&2; exit 1; }
awk -v workload=accounting -v workers=4 -v rate=1 -f "$MEH_BENCH_ROOT/coro/lock-summary.awk" \
	"$out/probe-test.stderr" > "$out/probe-test.summary"
awk '$1=="clock_source" || $1=="clock_resolution_ns" {print}' "$out/probe-test.stderr" > "$out/clock.txt"
awk '$1 == "untracked_hook_calls" && $2 != 0 {bad=1}
	$1 == "clock_errors" && $2 != 0 {bad=1}
	$1 == "lock" { rows++; for(i=3;i<=NF;i++) {split($i,p,"="); v[p[1]]=p[2]}
		if(v["kind"]!="state" || v["acquisitions"]!=40000 || v["wait_samples"]!=40000 || v["hold_samples"]!=40000) bad=1 }
	END {exit (bad || rows!=1)}' "$out/probe-test.stderr"
env -u MEH_CORO_LOCK_PROFILE_RATE "$timeout_bin" -k 5 30 "$out/probe-test" \
	> "$out/probe-disabled.stdout" 2> "$out/probe-disabled.stderr" \
	|| { cat "$out/probe-disabled.stderr" >&2; exit 1; }
[[ ! -s $out/probe-disabled.stdout && ! -s $out/probe-disabled.stderr ]]
rm "$out/probe-test"
cp -R "$stdlib" "$out/stdlib"
cp -R "$runtime_dir" "$out/runtime"
mkdir -p "$out/inputs/lock_probe"
cp "$MEH_BENCH_ROOT/coro/native/lock_probe.c" "$out/inputs/lock_probe/native.c"
cat > "$out/runtime/coro_lock_probe.meh" <<'MEH'
@mod runtime
extern fn meh_lock_probe_begin(lock:uint64, kind:int64) uint64
extern fn meh_lock_probe_acquired(lock:uint64, started:uint64, failures:int64, polls:int64)
extern fn meh_lock_probe_releasing(lock:uint64)
MEH
shasum -a 256 "$runtime_dir/coro_lock.meh" > "$out/original-lock.sha256"
# Fail closed if the source's structure changes, retaining the original file.
perl -0pe '
	$n = s/fn coroLockAcquire\(lock:uint64\)\n\{\n/fn coroLockAcquire(lock:uint64)\n{\n\tkind:int64 = 6\n\tif lock == coroStateLockWord { kind = 0 }\n\telse if lock == pendingWakeLock { kind = 1 }\n\telse if lock == coroArenaLock { kind = 2 }\n\telse if lock == coroSlabLock { kind = 3 }\n\telse if lock == coroPoolGlobalLock { kind = 4 }\n\telse if lock == schedStatsLock { kind = 5 }\n\tstarted:uint64 = 0\n\tif kind < 6 { started = meh_lock_probe_begin(lock, kind) }\n\tpolls:int64 = 0\n/;
	die "acquire signature changed\n" unless $n == 1;
	$n = s/for rawAtomicLoad32\(lock\) != 0 \{ rawCpuRelax\(\) \}/for rawAtomicLoad32(lock) != 0 { polls += 1; rawCpuRelax() }/;
	die "polling loop changed\n" unless $n == 1;
	$n = s/if result == 0\n\t\t\{/if result == 0\n\t\t{\n\t\t\tif kind < 6 { meh_lock_probe_acquired(lock, started, failures, polls) }/;
	die "acquisition branch changed\n" unless $n == 1;
	$n = s/if schedStatsEnabled \{ failures \+= 1 \}/failures += 1/;
	die "failure counter changed\n" unless $n == 1;
	$n = s/fn coroLockRelease\(lock:uint64\)\n\{/fn coroLockRelease(lock:uint64)\n{\n\tif lock == coroStateLockWord or lock == pendingWakeLock or lock == coroArenaLock or lock == coroSlabLock or lock == coroPoolGlobalLock or lock == schedStatsLock { meh_lock_probe_releasing(lock) }/;
	die "release signature changed\n" unless $n == 1;
' "$out/runtime/coro_lock.meh" > "$out/instrumented-lock.meh"
mv "$out/instrumented-lock.meh" "$out/runtime/coro_lock.meh"
shasum -a 256 "$out/runtime/coro_lock.meh" "$out/inputs/lock_probe/native.c" > "$out/instrumented.sha256"
(
	cd "$out/stdlib"
	rg --files -g '*.meh' -g '*.c' -g '*.h' -g '*.s' | LC_ALL=C sort |
		while IFS= read -r file; do shasum -a 256 "$file"; done
) > "$out/stdlib.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_TIMING_RATE
printf 'workload\tworkers\trate\tkind\taddresses\tacquisitions\tCAS_failures\tpolls\tsamples\tmean_wait_ns\tmax_wait_ns\tmean_hold_ns\tmax_hold_ns\n' > "$out/summary.tsv"
for name in fanout spawnwarm; do
	# Own the native implementation once, in the caller rather than both the
	# runtime archive and application. The zero-address call links the helper
	# before benchmark setup and is ignored by its accounting.
	{
		printf '@impl c meh_lock_probe_begin "lock_probe/native.c"\nextern fn meh_lock_probe_begin(lock:uint64, kind:int64) uint64\n'
		perl -0pe '$n = s/fn main\(\)\n\{/fn main()\n{\n\t_ = meh_lock_probe_begin(0, 0)/; die "main signature changed\n" unless $n == 1;' \
			"$MEH_BENCH_ROOT/coro/meh/$name.meh"
	} > "$out/inputs/$name.meh"
	shasum -a 256 "$out/inputs/$name.meh" >> "$out/instrumented.sha256"
	MEH_CACHE_DIR="$out/cache" \
		"$compiler" build "$out/inputs/$name.meh" --stdlib "$out/stdlib" --runtime-dir "$out/runtime" \
		--runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/$name" > "$out/$name.build.log" 2>&1 || { cat "$out/$name.build.log" >&2; exit 1; }
	for procs in 1 2 4 10; do
		for rate in 128 1024; do
			prefix="$out/$name-$procs-$rate"
			MEHPROCS="$procs" BENCH_TASKS=100000 MEH_CORO_STATS=0 MEH_CORO_LOCK_PROFILE_RATE="$rate" \
				"$timeout_bin" -k 5 120 "$out/$name" > "$prefix.stdout" 2> "$prefix.stderr" || { cat "$prefix.stderr" >&2; exit 1; }
			awk -v workload="$name" -v workers="$procs" -v rate="$rate" \
				-f "$MEH_BENCH_ROOT/coro/lock-summary.awk" "$prefix.stderr" >> "$out/summary.tsv"
		done
	done
done
shasum -a 256 -c "$out/tools.sha256" > "$out/tool-validation"
shasum -a 256 -c "$out/instrumented.sha256" > "$out/input-validation"
(cd "$out/stdlib"; shasum -a 256 -c "$out/stdlib.sha256") > "$out/stdlib-validation"
printf 'lock diagnostics complete\n' > "$out/DONE"
