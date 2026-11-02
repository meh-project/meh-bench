#!/usr/bin/env bash
# Compare complete compiler build costs with fixed input and an explicit output policy.
set -euo pipefail
ROOT=/Users/orb/src/meh
if [ "$#" -lt 3 ] || [ "$#" -gt 6 ]; then
	echo "usage: $0 BASELINE CANDIDATE NEW_OUTPUT_DIRECTORY [SAMPLES=7] [PIPELINE=neon] [OUTPUT_POLICY=identical]" >&2
	exit 2
fi
baseline="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
candidate="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
out="$3"
samples="${4:-7}"
pipeline="${5:-neon}"
output_policy="${6:-identical}"
case "$pipeline" in
	legacy|stack|locals|neon) ;;
	*) echo 'pipeline must be legacy, stack, locals or neon' >&2; exit 2 ;;
esac
case "$output_policy" in
	identical|per-builder) ;;
	*) echo 'output policy must be identical or per-builder' >&2; exit 2 ;;
esac
if [[ ! $samples =~ ^[1-9][0-9]*$ ]] || (( ${#samples} > 3 || samples > 100 )); then
	echo 'samples must be 1..100 without leading zeroes' >&2
	exit 2
fi
[ "$(uname -sm)" = "Darwin arm64" ]
[ -x "$baseline" ] && [ -x "$candidate" ]
timeout_bin=
if [ "$output_policy" = per-builder ]; then
	timeout_bin=$(command -v gtimeout || command -v timeout || true)
	[ -n "$timeout_bin" ] || { echo 'gtimeout or timeout is required for output validation' >&2; exit 2; }
fi
mkdir "$out"
out="$(cd "$out" && pwd)"
mkdir "$out/builders" "$out/outputs"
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
printf '%s\n' "$output_policy" >"$out/output-policy"
snapshot() {
	(cd "$ROOT"; rg --files mehc stdlib tests/toolchain/fixtures/arm64_reachability_edges.meh \
		tests/toolchain/fixtures/arm64_coroutine_numeric_loops.meh -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' |
		LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done)
}
snapshot >"$out/sources.sha256"
git -C "$ROOT" rev-parse HEAD >"$out/revision"
git -C "$ROOT" status --short >"$out/worktree-status"
shasum -a 256 "$out/builders/"* >"$out/builders.sha256"
shasum -a 256 "$0" "$ROOT/scripts/selfhost-lib.sh" "$ROOT/scripts/normalise-macho.pl" \
	"$ROOT/scripts/runtime-object-hashes.sh" "$ROOT/scripts/normalise-runtime-object.pl" \
	"$ROOT/bench/darwin-arm64/performance/medians.awk" >"$out/tools.sha256"
for variant in baseline candidate; do "$out/builders/$variant" version >"$out/$variant.version"; done
uname -a >"$out/host"
sysctl -n machdep.cpu.brand_string >>"$out/host"
printf 'MEH_LLVM_PREFIX=%s\nMEH_LLVM_SHARDS=%s\nMEHPROCS=%s\nCC=%s\nCXX=%s\n' \
	"${MEH_LLVM_PREFIX:-}" "${MEH_LLVM_SHARDS:-}" "${MEHPROCS:-}" "${CC:-}" "${CXX:-}" >"$out/tool-environment"
printf 'state\tsample\tbuilder\twall_s\tuser_s\tsystem_s\tpeak_rss_bytes\texecutable_bytes\n' >"$out/samples.tsv"
printf 'state\tsample\tbuilder\tnormalised_sha256\n' >"$out/normalised-hashes.tsv"
printf 'raw objects repeat within each builder; cross-builder objects normalise only the exact wrapper filename cache key in __TEXT,__cstring\n' >"$out/runtime-output-policy"
build() {
	local state="$1" sample="$2" variant="$3"
	local prefix="$out/$state-$sample-$variant" executable="$out/mehc"
	# Each builder keeps its own dependency keys, but both see the same absolute
	# cache path: runtime diagnostic source paths must remain identical.
	if [ -d "$out/cache-$variant" ]; then mv "$out/cache-$variant" "$out/cache"; fi
	echo "$state $sample $variant: building"
	local ceiling=0
	if [ "$state:$variant" = warm:candidate ]; then ceiling=1; fi
	# Frozen-input ceiling only; actual cache validation is intentionally omitted.
	if ! MEH_RUNTIME_CACHE_CEILING="$ceiling" /usr/bin/time -l -o "$prefix.resources" "$out/builders/$variant" build "$ROOT/mehc" \
		--stdlib "$ROOT/stdlib" --runtime full --static-runtime --static-stdlib \
		-Obalanced --force -o "$executable" >"$prefix.log" 2>&1; then
		cat "$prefix.log" >&2
		return 1
	fi
	if [ "$state" = cold ]; then cp "$executable" "$out/outputs/$variant"; fi
	# Validation, hashing and cache activation are outside the measured command.
	if ! "$executable" check "$ROOT/tests/toolchain/fixtures/arm64_reachability_edges.meh" \
		--stdlib "$ROOT/stdlib" >"$prefix.validation" 2>&1; then
		cat "$prefix.validation" >&2
		return 1
	fi
	local digest
	digest=$(selfhost_hash "$executable" "$out")
	local golden="$out/golden.sha256"
	if [ "$output_policy" = per-builder ]; then golden="$out/golden-$variant.sha256"; fi
	if [ "$state" = cold ] && { [ "$variant" = baseline ] || [ "$output_policy" = per-builder ]; }; then
		printf '%s\n' "$digest" >"$golden"
	fi
	if [ "$digest" != "$(cat "$golden")" ]; then
		echo "compiler content mismatch: $state $sample $variant ($digest)" >&2
		return 1
	fi
	printf '%s\t%s\t%s\t%s\n' "$state" "$sample" "$variant" "$digest" >>"$out/normalised-hashes.tsv"
	shasum -a 256 "$executable" >"$prefix.sha256"
	bash "$ROOT/scripts/runtime-object-hashes.sh" "$out/cache" "$ar_tool" "$prefix"
	shasum -a 256 -c "$out/sources.sha256" >"$prefix.sources-after"
	shasum -a 256 -c "$out/builders.sha256" >"$prefix.builders-after"
	if [ "$state" != cold ]; then
		cmp "$out/cold-1-$variant.runtime-sha256" "$prefix.runtime-sha256"
	fi
	if [ "$state:$variant" != cold:baseline ]; then
		cmp "$out/cold-1-baseline.runtime-normalised-sha256" "$prefix.runtime-normalised-sha256"
	fi
	if [ "$state" = cold ] && [ "$output_policy" = per-builder ]; then
		# Different machine passes may legitimately change the compiler image.
		# Exercise each distinct image's code generator before timing repeats;
		# warm images must still match their cold image under the normaliser.
		local smoke="$out/$variant-validation-program"
		if ! MEH_CACHE_DIR="$out/validation-cache-$variant" "$timeout_bin" -k 5 180 "$executable" build \
			"$ROOT/tests/toolchain/fixtures/arm64_coroutine_numeric_loops.meh" \
			--stdlib "$ROOT/stdlib" --runtime full --static-runtime --static-stdlib \
			-Obalanced --force -o "$smoke" >"$prefix.smoke-build.log" 2>&1; then
			cat "$prefix.smoke-build.log" >&2
			return 1
		fi
		if ! MEHPROCS=2 MEH_ARENA=1 MEH_ARENA_SIZE=1280 MEH_LEAK=1 \
			"$timeout_bin" -k 5 30 "$smoke" >"$prefix.smoke.stdout" 2>"$prefix.smoke.stderr"; then
			cat "$prefix.smoke.stdout" "$prefix.smoke.stderr" >&2
			return 1
		fi
		printf 'coroutine loop cache ok\n' >"$out/smoke-expected.stdout"
		printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' >"$out/smoke-expected.stderr"
		cmp "$out/smoke-expected.stdout" "$prefix.smoke.stdout"
		cmp "$out/smoke-expected.stderr" "$prefix.smoke.stderr"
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
shasum -a 256 -c "$out/tools.sha256" >"$out/tool-validation"
awk 'BEGIN { FS=OFS="\t";
	print "fixture", "backend", "sample", "batch_count", "status", "wall_s_per_run", "user_s_per_run", "system_s_per_run", "maxrss_bytes" }
	$1 == "warm" { print "compiler", $3, $2, 1, 0, $4, $5, $6, $7 }
' "$out/samples.tsv" >"$out/warm-timings.tsv"
awk -v samples="$samples" -v batches=1 -v fixtures=compiler -v backends='baseline candidate' \
	-f "$ROOT/bench/darwin-arm64/performance/medians.awk" "$out/warm-timings.tsv" >"$out/medians.tsv"
awk 'BEGIN { FS=OFS="\t";
	print "builder", "warm_samples", "median_wall_s", "median_user_s", "median_system_s", "median_peak_rss_KiB" }
	{ printf "%s\t%s\t%.2f\t%.2f\t%.2f\t%.0f\n", $2,$3,$5,$6,$7,$8/1024 }
' "$out/medians.tsv" >"$out/summary.tsv"
printf 'all complete builds and checks passed; output policy %s; raw runtime repeatability per builder and equality after wrapper filename cache-key normalisation verified\n' "$output_policy" >"$out/DONE"
echo "builder comparison complete: $out"
