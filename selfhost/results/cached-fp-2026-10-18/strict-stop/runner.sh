#!/usr/bin/env bash
# Compare compiler execution speed while holding the input and output pipeline fixed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
if [ "$#" -lt 3 ] || [ "$#" -gt 5 ]; then
	echo "usage: $0 BASELINE CANDIDATE NEW_OUTPUT_DIRECTORY [SAMPLES=7] [PIPELINE=neon]" >&2
	exit 2
fi
baseline="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
candidate="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
out="$3"
samples="${4:-7}"
pipeline="${5:-neon}"
case "$pipeline" in
	legacy|stack|locals|neon) ;;
	*) echo 'pipeline must be legacy, stack, locals or neon' >&2; exit 2 ;;
esac
if [[ ! $samples =~ ^[1-9][0-9]*$ ]] || (( ${#samples} > 3 || samples > 100 )); then
	echo 'samples must be 1..100 without leading zeroes' >&2
	exit 2
fi
[ "$(uname -sm)" = "Darwin arm64" ]
[ -x "$baseline" ] && [ -x "$candidate" ]
mkdir "$out"
out="$(cd "$out" && pwd)"
mkdir "$out/builders"
cp "$baseline" "$out/builders/baseline"
cp "$candidate" "$out/builders/candidate"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY
unset MEH_TRACE_PHASES MEH_LEAK MEH_PROFILE_OUTPUT MEH_CORO_STATS
export MEH_ARM64_PIPELINE="$pipeline"
export MEH_CACHE_DIR="$out/cache"
SELFHOST_SCRIPTS_DIR="$ROOT/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
ar_tool=$(command -v llvm-ar || xcrun --find ar)
printf '%s\n' "$ar_tool" >"$out/archive-tool"
printf '%s\n' "$pipeline" >"$out/pipeline"
snapshot() {
	(cd "$ROOT"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' |
		LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done)
}
snapshot >"$out/sources.sha256"
git -C "$ROOT" rev-parse HEAD >"$out/revision"
git -C "$ROOT" status --short >"$out/worktree-status"
shasum -a 256 "$out/builders/"* >"$out/builders.sha256"
for variant in baseline candidate; do "$out/builders/$variant" version >"$out/$variant.version"; done
uname -a >"$out/host"
sysctl -n machdep.cpu.brand_string >>"$out/host"
printf 'MEH_LLVM_PREFIX=%s\nMEH_LLVM_SHARDS=%s\nMEHPROCS=%s\nCC=%s\nCXX=%s\n' \
	"${MEH_LLVM_PREFIX:-}" "${MEH_LLVM_SHARDS:-}" "${MEHPROCS:-}" "${CC:-}" "${CXX:-}" >"$out/tool-environment"
printf 'state\tsample\tbuilder\twall_s\tuser_s\tsystem_s\tpeak_rss_bytes\texecutable_bytes\n' >"$out/samples.tsv"
printf 'state\tsample\tbuilder\tnormalised_sha256\n' >"$out/normalised-hashes.tsv"
runtime_hashes() {
	local prefix="$1"
	# Archive member names include temporary build timestamps. Compare every
	# member's complete object bytes in order; retain the original names too.
	(cd "$out/cache"; rg --files runtime-static -g '*.a' | LC_ALL=C sort |
		while IFS= read -r file; do
			local index=0 member digest
			"$ar_tool" t "$file" >"$prefix.runtime-members"
			while IFS= read -r member; do
				# Apple's ar lists its archive index; LLVM's ar omits it.
				case "$member" in __.SYMDEF|__.SYMDEF\ SORTED|/|//|/SYM64/) continue ;; esac
				index=$((index + 1))
				digest=$("$ar_tool" p "$file" "$member" | shasum -a 256)
				printf '%s\t%d\t%s\n' "$file" "$index" "${digest%% *}"
			done <"$prefix.runtime-members"
			[ "$index" -gt 0 ]
		done)
}
build() {
	local state="$1" sample="$2" variant="$3"
	local prefix="$out/$state-$sample-$variant" executable="$out/mehc"
	# Each builder keeps its own dependency keys, but both see the same absolute
	# cache path: runtime diagnostic source paths must remain identical.
	if [ -d "$out/cache-$variant" ]; then mv "$out/cache-$variant" "$out/cache"; fi
	echo "$state $sample $variant: building"
	if ! /usr/bin/time -l -o "$prefix.resources" "$out/builders/$variant" build "$ROOT/mehc" \
		--stdlib "$ROOT/stdlib" --runtime full --static-runtime --static-stdlib \
		-Obalanced --force -o "$executable" >"$prefix.log" 2>&1; then
		cat "$prefix.log" >&2
		return 1
	fi
	# Validation, hashing and cache activation are outside the measured command.
	if ! "$executable" check "$ROOT/tests/toolchain/fixtures/arm64_reachability_edges.meh" \
		--stdlib "$ROOT/stdlib" >"$prefix.validation" 2>&1; then
		cat "$prefix.validation" >&2
		return 1
	fi
	local digest
	digest=$(selfhost_hash "$executable" "$out")
	if [ "$state:$variant" = cold:baseline ]; then
		printf '%s\n' "$digest" >"$out/golden.sha256"
	fi
	if [ "$digest" != "$(cat "$out/golden.sha256")" ]; then
		echo "compiler content mismatch: $state $sample $variant ($digest)" >&2
		return 1
	fi
	printf '%s\t%s\t%s\t%s\n' "$state" "$sample" "$variant" "$digest" >>"$out/normalised-hashes.tsv"
	shasum -a 256 "$executable" >"$prefix.sha256"
	runtime_hashes "$prefix" >"$prefix.runtime-sha256"
	[ -s "$prefix.runtime-sha256" ]
	if [ "$state:$variant" != cold:baseline ]; then
		cmp "$out/cold-1-baseline.runtime-sha256" "$prefix.runtime-sha256"
	fi
	awk -v state="$state" -v sample="$sample" -v builder="$variant" \
		-v bytes="$(stat -f %z "$executable")" '
		$2 == "real" { wall=$1; user=$3; sys=$5; seen++ }
		$2 == "maximum" && $3 == "resident" { rss=$1; seen++ }
		END { if (seen != 2 || rss <= 0) exit 2;
			printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", state,sample,builder,wall,user,sys,rss,bytes }
	' "$prefix.resources" >>"$out/samples.tsv"
	mv "$out/cache" "$out/cache-$variant"
}
for variant in baseline candidate; do build cold 1 "$variant"; done
for ((sample=1; sample<=samples; sample++)); do
	order=(baseline candidate)
	if (( sample % 2 == 0 )); then order=(candidate baseline); fi
	for variant in "${order[@]}"; do build warm "$sample" "$variant"; done
done
snapshot >"$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
shasum -a 256 -c "$out/builders.sha256" >"$out/builder-validation"
awk 'BEGIN { FS=OFS="\t";
	print "fixture", "backend", "sample", "batch_count", "status", "wall_s_per_run", "user_s_per_run", "system_s_per_run", "maxrss_bytes" }
	$1 == "warm" { print "compiler", $3, $2, 1, 0, $4, $5, $6, $7 }
' "$out/samples.tsv" >"$out/warm-timings.tsv"
awk -v samples="$samples" -v batches=1 -v fixtures=compiler -v backends='baseline candidate' \
	-f "$ROOT/bench/darwin-arm64/performance/medians.awk" "$out/warm-timings.tsv" >"$out/medians.tsv"
printf 'all complete builds and checks passed; outputs and runtime object contents match\n' >"$out/DONE"
echo "builder comparison complete: $out"
