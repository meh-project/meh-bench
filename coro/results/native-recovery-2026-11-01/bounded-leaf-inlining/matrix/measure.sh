#!/usr/bin/env bash
set -euo pipefail
build_result=$(cd "${1:?build evidence required}" && pwd)
source_root=$(cd "${2:?frozen sources required}" && pwd)
RESULT_DIR=${3:?fresh timing directory required}
mkdir "$RESULT_DIR"
RESULT_DIR=$(cd "$RESULT_DIR" && pwd)
mkdir "$RESULT_DIR/logs"
ln -s "$build_result/bin" "$RESULT_DIR/bin"
for record in sources.sha256 sources.after.sha256 providers.sha256 binaries.sha256 provenance.txt commands.sh; do cp "$build_result/$record" "$RESULT_DIR/$record"; done
(cd "$source_root"; shasum -a 256 -c "$build_result/sources.after.sha256") > "$RESULT_DIR/sources.verify.log"
shasum -a 256 -c "$build_result/binaries.sha256" > "$RESULT_DIR/binaries.verify.log"
shasum -a 256 -c "$build_result/providers.sha256" > "$RESULT_DIR/providers.verify.log"
{
 date -u '+%Y-%m-%dT%H:%M:%SZ'
 printf 'build_result=%s\nsource_root=%s\n' "$build_result" "$source_root"
 printf 'Collect all samples after comparative builds and validation compilation finish; no build overlaps timing.\n'
} > "$RESULT_DIR/replay.txt"
workloads=(spawnwarm fanout mass pingpong select depth spawnburst spawnlocal)
WORKERS='1 2 4 10'
REPEATS=11
TIMEOUT_S=60
unset BENCH_TASKS MEH_ARM64_CORO_ARGS
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_ARM64_PIPELINE
unset MEH_ARENA MEH_ARENA_SIZE MEH_CORO_STATS MEH_CORO_TRACE MEH_PROFILE MEH_LEAK
unset MEH_CORO_TRACE_FILE MEH_PROFILE_FILE MEH_WORKERS
unset MEH_PROFILE_OUTPUT MEH_PROFILE_INTERVAL_US MEH_PROFILE_MAX_SAMPLES
unset MEH_CORO_TRACE_OUTPUT MEH_CORO_TRACE_MAX_EVENTS MEH_CORO_TRACE_SAMPLE_RATE
unset MEH_CORO_TIMING_RATE MEH_CORO_SECRECY MEH_MEMORY_STATS MEH_STACK_LIMIT MEH_STACK_SIZE
unset MEH_BACKEND_OBJECT_ONLY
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
(cd "$source_root"; shasum -a 256 -c "$build_result/sources.after.sha256") > "$RESULT_DIR/sources.closing.log"
shasum -a 256 -c "$build_result/binaries.sha256" > "$RESULT_DIR/binaries.closing.log"
shasum -a 256 -c "$build_result/providers.sha256" > "$RESULT_DIR/providers.closing.log"
date -u '+%Y-%m-%dT%H:%M:%SZ' >> "$RESULT_DIR/replay.txt"
