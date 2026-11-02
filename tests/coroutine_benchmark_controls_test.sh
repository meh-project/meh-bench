#!/bin/sh
set -eu

bench=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
root=${MEH_COMPILER_ROOT:-$bench/../meh}
MEH_BENCH_ROOT=${MEH_BENCH_ROOT:-$bench}
. "$root/scripts/bench-lib.sh"
bench_require_root "$root"
compiler="${1:-${MEH:-mehc}}"
stdlib="${2:-$root/stdlib}"
case "$compiler" in
	/*) ;;
	*/*) compiler="$PWD/$compiler" ;;
	*) compiler="$(command -v "$compiler" || true)" ;;
esac
case "$stdlib" in /*) ;; *) stdlib="$PWD/$stdlib" ;; esac
case "$(uname -s):$(uname -m)" in Darwin:arm64|Darwin:aarch64) ;; *) exit 0 ;; esac
timeout="$(command -v gtimeout || command -v timeout || true)"
if [ ! -x "$compiler" ] || [ ! -d "$stdlib" ] || [ -z "$timeout" ]; then
	echo "coroutine benchmark controls: compiler, stdlib and timeout are required" >&2
	exit 1
fi

tmp="$(mktemp -d "${TMPDIR:-/tmp}/meh-coro-benchmark-controls.XXXXXX")"
cleanup()
{
	rc=$?
	trap - EXIT
	if [ "$rc" -eq 0 ]; then
		rm -rf "$tmp"
	else
		echo "coroutine benchmark controls: artifacts preserved in $tmp" >&2
	fi
	exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

fail()
{
	echo "coroutine benchmark controls: $*" >&2
	for file in "$tmp"/*.build.log "$tmp"/*.stdout "$tmp"/*.stderr; do
		[ -f "$file" ] && { echo "--- $file" >&2; cat "$file" >&2; }
	done
	exit 1
}

check_output()
{
	name="$1"
	procs="$2"
	wanted=$((procs - 1))
	stdout="$tmp/$backend-$name-$procs.stdout"
	awk -v name="$name" -v wanted="$wanted" '
		function number(value) { return value ~ /^[0-9]+$/ }
		name == "poolcold" {
			if (NR == 1 && $1 == "pool_workers_created" && NF == 2 && number($2) && $2 == wanted) next
			if (NR == 2 && $1 == "bench_time_ns" && NF == 2 && number($2)) next
			if (NR == 3 && $1 == "bench_peak_rss_bytes" && NF == 2 && number($2)) next
			exit 1
		}
		name == "poolwake" {
			if (NR == 1 && $1 == "pool_workers_created" && NF == 2 && number($2) && $2 == 0) next
			if (NR == 2 && $1 == "pool_workers_acknowledged" && NF == 2 && number($2) && $2 == wanted) next
			if (NR == 3 && $1 == "bench_time_ns" && NF == 2 && number($2)) next
			if (NR == 4 && $1 == "bench_peak_rss_bytes" && NF == 2 && number($2)) next
			exit 1
		}
		END { expected = name == "poolcold" ? 3 : 4; if (NR != expected) exit 1 }
	' "$stdout" || fail "$name output did not match expected workers/timing/RSS for MEHPROCS=$procs"
	[ ! -s "$tmp/$backend-$name-$procs.stderr" ] || fail "$backend $name wrote unexpected stderr for MEHPROCS=$procs"
}

for backend in darwin-arm64 llvm; do
	for name in poolcold poolwake; do
		fixture="$MEH_BENCH_ROOT/coro/meh/$name.meh"
		buildlog="$tmp/$backend-$name.build.log"
		if ! env -u MEH_RUNTIME_LIB MEH_RUNTIME="${MEH_BOOTSTRAP_ROOT:-$root/../meh-bootstrap}/v0/runtime/meh_runtime.cpp" \
			MEH_BACKEND="${backend#darwin-arm64}" MEH_TRACE_PHASES=1 MEH_CACHE_DIR="$tmp/cache-$backend" \
			"$timeout" -k 5 180 "$compiler" build "$fixture" \
			-o "$tmp/$backend-$name" --runtime full --stdlib "$stdlib" \
			--static-runtime --static-stdlib --force -v >"$buildlog" 2>&1; then
			fail "$backend $name build failed"
		fi
		if [ "$backend" = darwin-arm64 ]; then
			grep -Eq '^MEH_PHASE END .* ok .* arm64-object$' "$buildlog" || fail "direct $name build did not emit a native object"
		fi
		for procs in 1 4; do
			if ! env -u MEH_ARENA -u MEH_ARENA_SIZE -u MEH_LEAK \
				-u MEH_CORO_STATS -u MEH_CORO_TRACE -u MEH_PROFILE \
				-u MEH_CORO_TRACE_FILE -u MEH_PROFILE_FILE MEHPROCS="$procs" \
				"$timeout" -k 3 30 "$tmp/$backend-$name" \
				>"$tmp/$backend-$name-$procs.stdout" 2>"$tmp/$backend-$name-$procs.stderr"; then
				fail "$backend $name run failed for MEHPROCS=$procs"
			fi
			check_output "$name" "$procs"
		done
	done
done

echo "coroutine benchmark controls: ok"
