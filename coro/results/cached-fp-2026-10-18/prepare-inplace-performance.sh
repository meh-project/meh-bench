#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-codegen-overhaul/coro-loop-cache
out="$work/performance-inplace"
mkdir "$out" "$out/inputs" "$out/builds" "$out/builders"
cp "$root/bench/coro/meh/numeric_leaf.meh" "$out/inputs/"
cp /tmp/meh-codegen-overhaul/preserved-carriers/fixpoint/third "$out/builders/baseline"
cp "$work/mehc-direct-float" "$out/builders/direct"
cp "$work/mehc-inplace" "$out/builders/candidate"
shasum -a 256 "$out/builders/"* > "$out/builders.sha256"
snapshot() {
	(cd "$root"; rg --files stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done)
}
snapshot > "$out/stdlib-before.sha256"
(cd "$work"; shasum -a 256 -c source-inplace.sha256) > "$out/private-source-validation"
timeout_bin=$(command -v gtimeout || command -v timeout)
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND_OBJECT_ONLY MEH_TRACE_PHASES MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
for variant in baseline direct candidate llvm; do
	compiler="$out/builders/$variant"; backend=
	if [[ $variant == llvm ]]; then compiler="$out/builders/baseline"; backend=llvm; fi
	binary="$out/builds/numeric_leaf-$variant"
	echo "preparing numeric leaf $variant"
	if ! MEH_BACKEND=$backend "$timeout_bin" -k 5 240 "$compiler" build "$out/inputs/numeric_leaf.meh" \
		--stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force \
		-o "$binary" > "$binary.build.log" 2>&1; then cat "$binary.build.log" >&2; exit 1; fi
	for family in 0 1; do
		MEHPROCS=1 BENCH_COUNT=16000000 BENCH_FAMILY=$family "$timeout_bin" -k 5 30 "$binary" > "$binary-$family.stdout" 2> "$binary-$family.stderr"
		[[ ! -s $binary-$family.stderr ]]
	done
	if [[ $variant != llvm ]]; then
		archive=$(awk '$1=="BUILD" && $2~/\/runtime-static\/.*\/libmeh_runtime[.]a:$/ { sub(/:$/, "", $2); path=$2 } END { if(!path) exit 1; print path }' "$binary.build.log")
		cp "$archive" "$out/runtime-$variant.a"
		: > "$out/runtime-$variant.sha256"
		/opt/homebrew/opt/llvm/bin/llvm-ar t "$archive" > "$out/runtime-$variant.members"
		member_index=0
		while IFS= read -r member; do
			member_index=$((member_index + 1))
			digest=$(/opt/homebrew/opt/llvm/bin/llvm-ar p "$archive" "$member" | shasum -a 256)
			printf '%s\t%s\n' "$member_index" "${digest%% *}" >> "$out/runtime-$variant.sha256"
		done < "$out/runtime-$variant.members"
		[[ $member_index -gt 0 ]]
	fi
done
cmp "$out/runtime-baseline.sha256" "$out/runtime-direct.sha256"
cmp "$out/runtime-baseline.sha256" "$out/runtime-candidate.sha256"
snapshot > "$out/stdlib-after.sha256"
cmp "$out/stdlib-before.sha256" "$out/stdlib-after.sha256"
shasum -a 256 -c "$out/builders.sha256" > "$out/builder-validation"
shasum -a 256 "$out/builds/numeric_leaf-baseline" "$out/builds/numeric_leaf-direct" "$out/builds/numeric_leaf-candidate" "$out/builds/numeric_leaf-llvm" > "$out/programs.sha256"
echo 'all preparations pass; native runtime object contents match' > "$out/PREPARED"
