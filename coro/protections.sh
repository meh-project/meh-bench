#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Compare optional protection costs using workload-owned clocks and RSS.
set -euo pipefail
DIR="$MEH_BENCH_ROOT/coro"
. "$MEH_BENCH_ROOT/compiler.sh"
MEHC="${MEHC:-mehc}"
bench_resolve_compiler MEHC
PROCS="${PROCS:-10}"
REPEATS="${REPEATS:-11}"
TIMEOUT_S="${TIMEOUT_S:-60}"
for value in "$PROCS" "$REPEATS" "$TIMEOUT_S"; do
	[[ $value =~ ^[1-9][0-9]*$ ]] || { echo "workers, repeats and timeout must be positive integers" >&2; exit 2; }
done
RESULT_DIR="${RESULT_DIR:-${TMPDIR:-/tmp}/meh-coro-protections-$$}"
if [[ -e "$RESULT_DIR/ordinary" || -e "$RESULT_DIR/samples.tsv" ]]; then
	echo "use a fresh RESULT_DIR: $RESULT_DIR already contains a comparison" >&2
	exit 2
fi
mkdir -p "$RESULT_DIR"
# Keep evidence, logs and binaries so findings can be investigated.
read -r -a configurations <<<"${CONFIGURATIONS:-ordinary full clear arithmetic address race leak checked race-checked}"
if (($#)); then workloads=("$@"); else
	read -r -a workloads <<<"${WORKLOADS:-spawnwarm fanout mass pingpong select depth spawnburst spawnlocal}"
fi
# Ordinary is always measured as the denominator, even for a selected subset.
configs=(ordinary)
for config in "${configurations[@]}"; do
	case "$config" in ordinary) continue ;; full|clear|arithmetic|address|race|leak|checked|race-checked) ;; *) echo "unknown configuration: $config" >&2; exit 2 ;; esac
	for existing in "${configs[@]}"; do [[ $existing != "$config" ]] || { echo "duplicate configuration: $config" >&2; exit 2; }; done
	configs+=("$config")
done
for name in "${workloads[@]}"; do
	[[ -f "$DIR/meh/$name.meh" ]] || { echo "unknown workload: $name" >&2; exit 2; }
done
# Clear inherited diagnostics and optional protections for both build and run.
for setting in $(compgen -e); do
	case "$setting" in MEH_PROFILE_*|MEH_CORO_TRACE_*|MEH_CORO_STATS|MEH_CORO_TIMING_RATE|MEH_MEMORY_STATS|MEH_CORO_SECRECY|MEH_LEAK|MEH_LEAKCHECK|MEH_TRACE_*|ASAN_OPTIONS|UBSAN_OPTIONS|TSAN_OPTIONS|LSAN_OPTIONS|MEH_RUNTIME_LIB) unset "$setting" ;; esac
done
export MEHPROCS="$PROCS"
settings() {
	local config=$1
	flags=(--opt=balanced --force --verbose)
	run_env=("MEHPROCS=$PROCS")
	[[ $config == ordinary ]] || flags+=(--runtime full)
	if [[ ${FIXED_WORKERS:-0} == 1 ]]; then flags+=(--workers "$PROCS"); fi
	case "$config" in address|checked) flags+=(--asan); run_env+=(ASAN_OPTIONS=halt_on_error=1:abort_on_error=1) ;; esac
	case "$config" in arithmetic|checked) flags+=(--ubsan); run_env+=(UBSAN_OPTIONS=halt_on_error=1:abort_on_error=1) ;; esac
	case "$config" in race|race-checked) flags+=(--race); run_env+=(TSAN_OPTIONS=halt_on_error=1:exitcode=66) ;; esac
	case "$config" in clear|checked|race-checked) run_env+=(MEH_CORO_SECRECY=clear) ;; esac
	case "$config" in leak|checked|race-checked) run_env+=(MEH_LEAK=1) ;; esac
}
fail() { echo "FAIL: $* (artefacts: $RESULT_DIR)" >&2; exit 1; }
run_workload() {
	local binary=$1 log=$2
	if ! env "${run_env[@]}" perl -e 'alarm shift; exec @ARGV' "$TIMEOUT_S" "$binary" >"$log" 2>&1; then
		cat "$log" >&2; fail "workload failed or timed out: $binary"
	fi
	if grep -Eqi 'ERROR: (AddressSanitizer|LeakSanitizer)|WARNING: ThreadSanitizer|runtime error:|meh leak report: [1-9]' "$log"; then
		cat "$log" >&2; fail "protection finding: $binary"
	fi
}
bench_report_compiler Meh "$MEHC"
shasum -a 256 "$MEHC"
printf 'Checkout: '; git -C "$MEH_BENCH_ROOT" rev-parse HEAD; git -C "$ROOT" rev-parse HEAD
git -C "$ROOT" diff --stat
uname -a
printf 'PROCS=%s REPEATS=%s TIMEOUT_S=%s FIXED_WORKERS=%s BENCH_TASKS=%s\n' "$PROCS" "$REPEATS" "$TIMEOUT_S" "${FIXED_WORKERS:-0}" "${BENCH_TASKS:-workload default}"
env | sort | awk '/^(MEH_LLVM_PREFIX|MEH_ARENA|MEH_ARENA_SIZE|MEH_STACK_SIZE|MEH_STACK_LIMIT|BENCH_TASKS)=/'
echo 'ASan: linked interceptors only; generated Meh accesses, allocator slabs and migrating coroutine stacks are not ASan-instrumented.'
echo 'UBSan: generated signed add/subtract/multiply overflow checks; mandatory checks remain enabled.'
active=()
failures=0
for config in "${configs[@]}"; do
	settings "$config"
	# The compiler currently supports race mode only on these native targets.
	case "$config:$(uname -s):$(uname -m)" in
		race:Darwin:arm64|race-checked:Darwin:arm64|race:Darwin:x86_64|race-checked:Darwin:x86_64|race:Linux:x86_64|race-checked:Linux:x86_64|race:Linux:aarch64|race-checked:Linux:aarch64) ;;
		race:*|race-checked:*) echo "OMITTED $config: unsupported native race target"; continue ;;
	esac
	set +e
	(
	set -e
	printf '%s flags:' "$config"; printf ' %q' "${flags[@]}"; printf '\nenvironment:'; printf ' %q' "${run_env[@]}"; printf '\n'
	mkdir -p "$RESULT_DIR/$config"
	case "$config" in arithmetic|checked)
		fault="$RESULT_DIR/$config/overflow"
		if ! MEH_CACHE_DIR="$RESULT_DIR/$config/cache" "$MEHC" build "$ROOT/tests/safety/arith_overflow.meh" -o "$fault" "${flags[@]}" >"$fault.build.log" 2>&1; then
			cat "$fault.build.log" >&2; fail 'could not build arithmetic activation fixture'
		fi
		if env "${run_env[@]}" perl -e 'alarm shift; exec @ARGV' "$TIMEOUT_S" "$fault" >"$fault.log" 2>&1; then
			fail 'arithmetic overflow was accepted'
		fi
		grep -q 'signed integer arithmetic overflow' "$fault.log" || fail 'arithmetic fixture failed without an overflow diagnostic'
		;;
	esac
	case "$config" in race|race-checked)
		fault="$RESULT_DIR/$config/race-fault"
		if ! MEH_CACHE_DIR="$RESULT_DIR/$config/cache" "$MEHC" build "$ROOT/tests/toolchain/race_meh.meh" -o "$fault" "${flags[@]}" --workers=3 >"$fault.build.log" 2>&1; then
			cat "$fault.build.log" >&2; fail 'could not build race activation fixture'
		fi
		if env "${run_env[@]}" MEHPROCS=3 perl -e 'alarm shift; exec @ARGV' "$TIMEOUT_S" "$fault" >"$fault.log" 2>&1; then
			fail 'data race was accepted'
		fi
		grep -qi 'ThreadSanitizer.*data race' "$fault.log" || fail 'race fixture failed without a data-race diagnostic'
		;;
	esac
	case "$config" in leak|checked|race-checked)
		fault="$RESULT_DIR/$config/leak-fault"
		if ! MEH_CACHE_DIR="$RESULT_DIR/$config/cache" "$MEHC" build "$ROOT/tests/memory/leak_cycle.meh" -o "$fault" "${flags[@]}" >"$fault.build.log" 2>&1; then
			cat "$fault.build.log" >&2; fail 'could not build leak activation fixture'
		fi
		if ! env "${run_env[@]}" perl -e 'alarm shift; exec @ARGV' "$TIMEOUT_S" "$fault" >"$fault.log" 2>&1; then
			cat "$fault.log" >&2; fail 'leak activation fixture failed or timed out'
		fi
		grep -Eq '[1-9][0-9]* x class' "$fault.log" || fail 'class cycle was not reported'
		;;
	esac
	for name in "${workloads[@]}"; do
		bin="$RESULT_DIR/$config/$name"
		if ! MEH_CACHE_DIR="$RESULT_DIR/$config/cache" "$MEHC" build "$DIR/meh/$name.meh" -o "$bin" "${flags[@]}" >"$bin.build.log" 2>&1; then
			cat "$bin.build.log" >&2; fail "build $config/$name"
		fi
		nm "$bin" >"$bin.symbols"
		case $(uname -s) in
			Darwin) otool -L "$bin" >>"$bin.symbols" ;;
			*) ldd "$bin" >>"$bin.symbols" ;;
		esac
		case "$config" in address|checked) grep -qi asan "$bin.symbols" || fail 'ASan runtime absent' ;; esac
		case "$config" in race|race-checked) grep -qi __tsan "$bin.symbols" || fail 'ThreadSanitizer instrumentation absent' ;;
			*) if grep -qi __tsan "$bin.symbols"; then fail 'unexpected ThreadSanitizer dependency'; fi ;; esac
		# Activation checks are separate from acceptance timings.
		case "$config" in clear|checked|race-checked)
			run_env+=(MEH_CORO_STATS=1)
			run_workload "$bin" "$bin.activation.log"
			grep -Eq 'scrub_bytes=[1-9][0-9]*' "$bin.activation.log" || fail 'storage scrubbing did not activate'
			settings "$config" ;;
		esac
		case "$config" in leak|checked|race-checked)
			run_workload "$bin" "$bin.leak-activation.log"
			grep -q '^meh leak report:' "$bin.leak-activation.log" || fail 'leak reporting did not activate' ;;
		esac
	done
	)
	status=$?
	set -e
	if ((status)); then
		echo "FAILED configuration: $config"
		failures=$((failures+1))
	else
		active+=("$config")
	fi
done
[[ ${active[0]:-} == ordinary ]] || fail 'ordinary baseline failed'
: > "$RESULT_DIR/samples.tsv"
for name in "${workloads[@]}"; do
	for ((repeat=0; repeat<REPEATS; repeat++)); do
		for ((index=0; index<${#active[@]}; index++)); do
			config=${active[$(((repeat+index)%${#active[@]}))]}
			[[ ! -f "$RESULT_DIR/$config/$name.failed" ]] || continue
			settings "$config"
			log="$RESULT_DIR/$config/$name.$repeat.log"
			set +e
			(run_workload "$RESULT_DIR/$config/$name" "$log")
			status=$?
			set -e
			if ((status)); then
				: > "$RESULT_DIR/$config/$name.failed"
				failures=$((failures+1))
				continue
			fi
			awk -v n="$name" -v c="$config" -v r="$repeat" '
				$1=="bench_time_ns" && $2 ~ /^[0-9]+$/ { t=$2 }
				$1=="bench_peak_rss_bytes" && $2 ~ /^[0-9]+$/ { m=$2 }
				END { if (t<=0 || m<=0) exit 1; print n,c,r,t,m }' "$log" >>"$RESULT_DIR/samples.tsv" || fail "invalid measurements: $log"
		done
	done
	printf '\n%-12s %-14s %12s %12s %12s %12s %8s %8s\n' workload configuration median_ns p95_ns max_ns peak_RSS time_x memory_x
	for config in "${active[@]}"; do
		if [[ -f "$RESULT_DIR/$config/$name.failed" || -f "$RESULT_DIR/ordinary/$name.failed" ]]; then
			printf '%-12s %-14s FAILED\n' "$name" "$config"
			continue
		fi
		read -r median p95 maximum rss <<<"$(awk -v n="$name" -v c="$config" '$1==n && $2==c {print $4,$5}' "$RESULT_DIR/samples.tsv" | sort -n | awk '{v[NR]=$1; if($2>rss)rss=$2} END {i=int(NR*.95); if(i<NR*.95)i++; m=NR%2?v[(NR+1)/2]:(v[NR/2]+v[NR/2+1])/2; print m,v[i],v[NR],rss}')"
		if [[ $config == ordinary ]]; then base_time=$median; base_rss=$rss; fi
		awk -v n="$name" -v c="$config" -v m="$median" -v p="$p95" -v x="$maximum" -v r="$rss" -v b="$base_time" -v br="$base_rss" 'BEGIN {printf "%-12s %-14s %12.0f %12.0f %12.0f %12.0f %8.3f %8.3f\n",n,c,m,p,x,r,m/b,r/br}'
	done
done
echo "Protection results: $RESULT_DIR"
((failures == 0)) || exit 1
