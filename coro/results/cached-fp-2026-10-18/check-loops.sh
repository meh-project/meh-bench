#!/usr/bin/env bash
set -euo pipefail
compiler=${1:?compiler path required}
stdlib=${2:?standard library path required}
work=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
timeout_bin=$(command -v gtimeout || command -v timeout)
printf 'coroutine loop cache ok\n' > "$work/expected"
for mode in stack neon llvm; do
	backend=; pipeline=$mode
	if [[ $mode == llvm ]]; then backend=llvm; pipeline=stack; fi
	MEH_BACKEND=$backend MEH_ARM64_PIPELINE=$pipeline MEH_CACHE_DIR="$work/cache" \
		"$timeout_bin" -k 5 180 "$compiler" build "$work/loops.meh" --stdlib "$stdlib" \
		--runtime full --static-runtime --static-stdlib -Obalanced -o "$work/$mode" --force \
		> "$work/$mode.log" 2>&1 || { cat "$work/$mode.log" >&2; exit 1; }
	for procs in 1 2 4 10; do
		for arena in 0 1; do
			MEHPROCS=$procs MEH_ARENA=$arena MEH_ARENA_SIZE=1280 MEH_LEAK=1 \
				"$timeout_bin" -k 5 30 "$work/$mode" > "$work/stdout" 2> "$work/stderr"
			cmp "$work/expected" "$work/stdout"
			rg -q '^meh leak report: 0 object\(s\) never freed \(0 bytes total\)$' "$work/stderr"
		done
	done
done
printf 'coroutine loop differential checks passed\n'
