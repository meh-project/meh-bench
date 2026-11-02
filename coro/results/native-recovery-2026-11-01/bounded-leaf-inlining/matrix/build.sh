#!/usr/bin/env bash
# Compare identical workloads with native baseline/candidate and fresh LLVM.
set -euo pipefail
unset BENCH_TASKS MEH_ARM64_CORO_ARGS
ROOT=${FROZEN_SOURCE}
MEHC=${MEHC:-mehc}
. "$ROOT/bench/compiler.sh"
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
	(cd "$ROOT"; rg --files mehc stdlib bench/coro/meh | LC_ALL=C sort |
		while IFS= read -r file; do
			case "$file" in *.meh|*.s|*.c|*.cpp|*.h) shasum -a 256 "$file" ;; esac
		done)
}
manifest > "$RESULT_DIR/sources.sha256"
{
	date -u '+%Y-%m-%dT%H:%M:%SZ'
	uname -srm
	git -C "$ROOT" rev-parse HEAD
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
			"$compiler" build "$ROOT/bench/coro/meh/$name.meh" --stdlib "$ROOT/stdlib"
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
printf 'all comparative builds completed\n'
