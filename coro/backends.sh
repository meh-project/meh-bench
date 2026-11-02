#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Compare identical workloads with native baseline/candidate and fresh LLVM.
set -euo pipefail
MEHC=${MEHC:-mehc}
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
BASELINE_MEHC=${BASELINE_MEHC:?set BASELINE_MEHC to the preserved native compiler}
bench_resolve_compiler BASELINE_MEHC
RESULT_DIR=${RESULT_DIR:?set RESULT_DIR to a fresh evidence directory}
REPEATS=${REPEATS:-11}
WORKERS=${WORKERS:-'1 2 4 10'}
TIMEOUT_S=${TIMEOUT_S:-60}
case "$REPEATS" in ''|*[!0-9]*|0) echo 'REPEATS must be positive' >&2; exit 1 ;; esac
for workers in $WORKERS; do
	case "$workers" in ''|*[!0-9]*|0) echo 'WORKERS must contain positive integers' >&2; exit 1 ;; esac
done
mkdir "$RESULT_DIR"
RESULT_DIR=$(cd "$RESULT_DIR" && pwd)
mkdir "$RESULT_DIR/bin" "$RESULT_DIR/logs"
workloads=(spawnwarm fanout mass pingpong select depth spawnburst spawnlocal)
if (( $# )); then workloads=("$@"); fi
for name in "${workloads[@]}"; do
	case "$name" in spawnwarm|fanout|mass|pingpong|select|depth|spawnburst|spawnlocal) ;;
	*) echo "unknown comparative workload: $name" >&2; exit 1 ;; esac
done
# No inherited profiling, larger arenas, fixed workers or optional protection
# may silently change one side of a comparison. Builds finish before timing.
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_ARM64_PIPELINE
unset MEH_ARENA MEH_ARENA_SIZE MEH_CORO_STATS MEH_CORO_TRACE MEH_PROFILE MEH_LEAK
unset MEH_CORO_TRACE_FILE MEH_PROFILE_FILE MEH_WORKERS
unset MEH_PROFILE_OUTPUT MEH_PROFILE_INTERVAL_US MEH_PROFILE_MAX_SAMPLES
unset MEH_CORO_TRACE_OUTPUT MEH_CORO_TRACE_MAX_EVENTS MEH_CORO_TRACE_SAMPLE_RATE
unset MEH_CORO_TIMING_RATE MEH_CORO_SECRECY MEH_MEMORY_STATS MEH_STACK_LIMIT MEH_STACK_SIZE
unset MEH_BACKEND_OBJECT_ONLY
manifest() {
	(cd "$ROOT"; rg --files mehc stdlib "$MEH_BENCH_ROOT/coro/meh" | LC_ALL=C sort |
		while IFS= read -r file; do
			case "$file" in *.meh|*.s|*.c|*.cpp|*.h) shasum -a 256 "$file" ;; esac
		done)
}
manifest > "$RESULT_DIR/sources.sha256"
{
	date -u '+%Y-%m-%dT%H:%M:%SZ'
	uname -srm
	git -C "$MEH_BENCH_ROOT" rev-parse HEAD; git -C "$ROOT" rev-parse HEAD
	git -C "$ROOT" status --short
	bench_report_compiler baseline "$BASELINE_MEHC"
	bench_report_compiler candidate "$MEHC"
	shasum -a 256 "$BASELINE_MEHC" "$MEHC"
	printf 'optimisation=balanced linkage=embedded workers=dynamic repeats=%s workers=%s tasks=%s\n' \
		"$REPEATS" "$WORKERS" "${BENCH_TASKS:-workload default}"
} > "$RESULT_DIR/provenance.txt"
for variant in baseline native llvm; do
	compiler=$MEHC; backend=
	if [[ $variant == baseline ]]; then compiler=$BASELINE_MEHC; fi
	if [[ $variant == llvm ]]; then backend=llvm; fi
	for name in "${workloads[@]}"; do
		command=(env MEH_BACKEND="$backend" MEH_CACHE_DIR="$RESULT_DIR/cache-$variant"
			"$compiler" build "$MEH_BENCH_ROOT/coro/meh/$name.meh" --stdlib "$ROOT/stdlib"
			--static-runtime --static-stdlib --opt=balanced --force -v -o "$RESULT_DIR/bin/$variant-$name")
		printf '%q ' "${command[@]}" >> "$RESULT_DIR/commands.sh"
		printf '\n' >> "$RESULT_DIR/commands.sh"
		if ! "${command[@]}" > "$RESULT_DIR/logs/$variant-$name.build" 2>&1; then
			cat "$RESULT_DIR/logs/$variant-$name.build" >&2; exit 1
		fi
	done
done
find "$RESULT_DIR" -type f \( -name '*.a' -o -name '*.dylib' -o -name '*.so' \) -print |
	LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done > "$RESULT_DIR/providers.sha256"
shasum -a 256 "$RESULT_DIR"/bin/* > "$RESULT_DIR/binaries.sha256"
manifest > "$RESULT_DIR/sources.after.sha256"
cmp "$RESULT_DIR/sources.sha256" "$RESULT_DIR/sources.after.sha256"
printf 'workload\tworkers\trepeat\tvariant\ttime_ns\tpeak_rss_bytes\n' > "$RESULT_DIR/samples.tsv"
for name in "${workloads[@]}"; do
	for workers in $WORKERS; do
		for ((repeat=1; repeat<=REPEATS; repeat++)); do
			order='baseline native llvm'
			if (( repeat % 2 == 0 )); then order='llvm native baseline'; fi
			for variant in $order; do
				log="$RESULT_DIR/logs/$name-$workers-$repeat-$variant"
				if ! MEHPROCS=$workers perl -e 'alarm shift; exec @ARGV' "$TIMEOUT_S" \
					"$RESULT_DIR/bin/$variant-$name" > "$log.stdout" 2> "$log.stderr"; then
					cat "$log.stdout" "$log.stderr" >&2; exit 1
				fi
				[[ ! -s $log.stderr ]] || { cat "$log.stderr" >&2; exit 1; }
				values=$(awk '
					$1 == "bench_time_ns" && NF == 2 && $2 ~ /^[0-9]+$/ {time=$2; times++}
					$1 == "bench_peak_rss_bytes" && NF == 2 && $2 ~ /^[0-9]+$/ {rss=$2; counts++}
					END {if (times != 1 || counts != 1) exit 1; printf "%s\t%s", time, rss}
				' "$log.stdout")
				printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$workers" "$repeat" "$variant" "$values" >> "$RESULT_DIR/samples.tsv"
			done
		 done
	done
done
awk -F '\t' '
	NR == 1 {next}
	{key=$1 FS $2 FS $4; count[key]++; samples[key,count[key]]=$5; if ($6 > peak[key]) peak[key]=$6}
	END {
		print "workload\tworkers\tvariant\tmedian_ns\tp95_ns\tpeak_rss_bytes"
		for (key in count) {
			n=count[key]
			for (i=1; i<=n; i++) for (j=i+1; j<=n; j++) if (samples[key,i]>samples[key,j]) {
				tmp=samples[key,i]; samples[key,i]=samples[key,j]; samples[key,j]=tmp
			}
			median=samples[key,int((n+1)/2)]; if (n%2==0) median=(median+samples[key,n/2+1])/2
			p95=int(n*0.95); if (p95<n*0.95) p95++
			printf "%s\t%.0f\t%.0f\t%.0f\n", key, median, samples[key,p95], peak[key]
		}
	}' "$RESULT_DIR/samples.tsv" > "$RESULT_DIR/summary.tsv"
cat "$RESULT_DIR/summary.tsv"
if (( REPEATS < 11 )); then echo 'Diagnostic only: fewer than eleven samples per variant.' >&2; fi
