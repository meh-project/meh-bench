#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/leaf-scratch
mkdir "$out/inputs" "$out/builds" "$out/objects" "$out/smokes"
for fixture in fanout spawnwarm numeric_leaf; do cp "$root/bench/coro/meh/$fixture.meh" "$out/inputs/"; done
shasum -a 256 "$out/baseline" "$out/candidate" "$out/inputs/"* "$root/stdlib/runtime/coro.meh" > "$out/program-inputs.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-perf"
for variant in baseline candidate; do
	for fixture in fanout spawnwarm numeric_leaf; do
		binary="$out/builds/$fixture-$variant"
		if ! gtimeout -k 5 240 "$out/$variant" build "$out/inputs/$fixture.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log"; exit 1; fi
		if ! MEH_BACKEND_OBJECT_ONLY=1 gtimeout -k 5 120 "$out/$variant" build "$out/inputs/$fixture.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/objects/$fixture-$variant.o" > "$binary.object.log" 2>&1; then cat "$binary.object.log"; exit 1; fi
		for workers in 1 2 4 10; do
			families=(0); if [[ $fixture == numeric_leaf ]]; then families=(0 1); fi
			for family in "${families[@]}"; do
				prefix="$out/smokes/$fixture-$variant-$workers-$family"
				if ! MEHPROCS=$workers BENCH_TASKS=1000 BENCH_COUNT=101 BENCH_FAMILY=$family MEH_LEAK=1 gtimeout -k 5 30 "$binary" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stdout" "$prefix.stderr"; exit 1; fi
				printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' | cmp - "$prefix.stderr"
			done
		done
	done
done
for variant in baseline candidate; do
	llvm-objdump -d --no-show-raw-insn "$out/objects/numeric_leaf-$variant.o" > "$out/objects/numeric_leaf-$variant.disassembly"
done
shasum -a 256 -c "$out/program-inputs.sha256" > "$out/program-input-validation"
shasum -a 256 "$out/builds/"*-baseline "$out/builds/"*-candidate > "$out/programs.sha256"
echo complete > "$out/BUILD-DONE"
