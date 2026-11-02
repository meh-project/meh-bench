#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-codegen-overhaul/coro-leaf
runtime_hashes() {
	local archive="$1" member digest index=0
	while IFS= read -r member; do
		index=$((index + 1))
		digest=$(/opt/homebrew/opt/llvm/bin/llvm-ar p "$archive" "$member" | shasum -a 256)
		printf '%s\t%s\n' "$index" "${digest%% *}"
	done < <(/opt/homebrew/opt/llvm/bin/llvm-ar t "$archive")
}
for variant in baseline candidate llvm; do
 compiler="$out/mehc"
 backend=''
 if [[ $variant == baseline ]]; then compiler=/tmp/meh-codegen-overhaul/raw5-current/fixpoint/third; fi
 if [[ $variant == llvm ]]; then backend=llvm; fi
 MEH_BACKEND=$backend MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/perf-cache" "$compiler" build "$root/bench/coro/meh/numeric_leaf.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/numeric-$variant" > "$out/numeric-$variant.build.log" 2>&1 || { cat "$out/numeric-$variant.build.log"; exit 1; }
 for family in 0 1; do
  for count in 1 100 101 8000000; do
   MEHPROCS=1 BENCH_COUNT=$count BENCH_FAMILY=$family "$out/numeric-$variant"
  done
 done
 if [[ $variant != llvm ]]; then
  archive=$(rg --files "$out/perf-cache/runtime-static" -g '*.a')
  cp "$archive" "$out/runtime-$variant.a"
  runtime_hashes "$out/runtime-$variant.a" > "$out/runtime-$variant.sha256"
  MEH_BACKEND= MEH_ARM64_PIPELINE=neon MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$out/perf-cache" "$compiler" build "$root/bench/coro/meh/numeric_leaf.meh" --stdlib "$root/stdlib" -Obalanced --force -o "$out/numeric-$variant.o" > "$out/numeric-$variant.object.log" 2>&1 || { cat "$out/numeric-$variant.object.log"; exit 1; }
 fi
 done
