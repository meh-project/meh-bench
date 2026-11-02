#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-gzip-overlap-flush-20261018
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH="$out/compiler-wrapper"
for backend in native llvm; do
	export MEH_BACKEND='' MEH_CACHE_DIR="$out/cache-tests-$backend"
	if [[ $backend == llvm ]]; then export MEH_BACKEND=llvm; fi
	for suite in gzip_differential_test gzip_tar_test; do
		if ! gtimeout -k 5 600 bash "$root/tests/gzip/$suite.sh" "$MEH" > "$out/$backend-$suite.log" 2>&1; then
			cat "$out/$backend-$suite.log"; exit 1
		fi
		echo "$backend $suite passed"
	done
done
