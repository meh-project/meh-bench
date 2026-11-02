#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-codegen-overhaul/coro-loop-cache
compiler="$work/mehc-inplace"
stdlib=/Users/orb/src/meh/stdlib
out="$work/inplace-edge-results"
mkdir "$out"
timeout_bin=$(command -v gtimeout || command -v timeout)
printf 'cached FP edge cases ok\n' > "$out/expected"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected-leaks"
for mode in stack neon llvm; do
	backend=; pipeline=$mode
	if [[ $mode == llvm ]]; then backend=llvm; pipeline=stack; fi
	if ! MEH_BACKEND=$backend MEH_ARM64_PIPELINE=$pipeline MEH_CACHE_DIR="$work/performance-direct/cache" \
		"$timeout_bin" -k 5 180 "$compiler" build "$work/inplace-edge" --stdlib "$stdlib" \
		--runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/$mode" > "$out/$mode.build.log" 2>&1; then
		cat "$out/$mode.build.log" >&2; exit 1
	fi
	for procs in 1 2 4 10; do
		for arena in 0 1; do
			prefix="$out/$mode-$procs-$arena"
			if ! MEHPROCS=$procs MEH_ARENA=$arena MEH_ARENA_SIZE=1280 MEH_LEAK=1 \
				"$timeout_bin" -k 5 30 "$out/$mode" > "$prefix.stdout" 2> "$prefix.stderr"; then
				cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1
			fi
			cmp "$out/expected" "$prefix.stdout"
			cmp "$out/expected-leaks" "$prefix.stderr"
		done
	done
done
printf 'all 24 worker/arena/pipeline checks pass; signed zero, subnormal, infinity and NaN cases match\n' > "$out/DONE"
