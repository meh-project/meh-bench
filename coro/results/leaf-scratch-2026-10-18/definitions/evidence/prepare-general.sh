#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/leaf-scratch
out="$work/general"
mkdir "$out" "$out/inputs" "$out/builds"
fixtures=(hot_loop float_math string_scan interface_dispatch numeric_arrays numeric_maps numeric_calls parse_records syntax_tool)
for fixture in "${fixtures[@]}"; do cp "$root/bench/darwin-arm64/performance/$fixture.meh" "$root/bench/darwin-arm64/performance/$fixture.expected" "$out/inputs/"; done
shasum -a 256 "$work/baseline" "$work/candidate" "$out/inputs/"* > "$out/inputs.sha256"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_ARENA MEH_ARENA_SIZE
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
for variant in baseline candidate llvm; do
	compiler="$work/$variant"; backend=''
	if [[ $variant == llvm ]]; then compiler="$work/baseline"; backend=llvm; fi
	for fixture in "${fixtures[@]}"; do
		binary="$out/builds/$fixture-$variant"
		if ! MEH_BACKEND=$backend gtimeout -k 5 240 "$compiler" build "$out/inputs/$fixture.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log"; exit 1; fi
		gtimeout -k 5 30 "$binary" > "$binary.stdout" 2> "$binary.stderr"
		cmp "$out/inputs/$fixture.expected" "$binary.stdout"
		[[ ! -s $binary.stderr ]]
		printf '%s %s prepared\n' "$fixture" "$variant"
	done
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-validation"
shasum -a 256 "$out/builds/"*-baseline "$out/builds/"*-candidate "$out/builds/"*-llvm > "$out/programs.sha256"
echo complete > "$out/PREPARED"
