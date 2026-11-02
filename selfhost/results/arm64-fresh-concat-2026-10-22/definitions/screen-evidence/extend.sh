#!/usr/bin/env bash
set -euo pipefail
ROOT=/Users/orb/src/meh
base=$ROOT/.bench-work/evidence/arm64-fresh-concat
out=$base/compiler-pairs
samples=7
output_policy=per-builder
ar_tool=$(cat "$out/archive-tool")
[[ -f $base/COMPARE-DONE && -f $out/DONE ]] || exit 1
# Warm-only continuation reuses both existing caches. The first cohort's observed
# transient footprint was under 50 MB; reserve 65 MB here. Full cold runs retain
# their 125 MB guard. Keep the hard 3,000,000,000-byte ceiling.
(( $(du -sk "$ROOT/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 )) || exit 1
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp MEH_CACHE_DIR=$out/cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT CXX MEH_LLVM_PREFIX MEH_CAPTURE_DIR
SELFHOST_SCRIPTS_DIR=$ROOT/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
shasum -a 256 -c "$base/extension-inputs.sha256" > "$base/extension-inputs-before"
shasum -a 256 -c "$out/builders.sha256" > "$base/extension-builders-before"
shasum -a 256 -c "$out/tools.sha256" > "$base/extension-tools-before"
snapshot() {
	(cd "$ROOT"; rg --files mehc stdlib tests/toolchain/fixtures/arm64_reachability_edges.meh \
		tests/toolchain/fixtures/arm64_coroutine_numeric_loops.meh -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' |
		LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done)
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
		-Obalanced --cpu generic --force -o "$executable" >"$prefix.log" 2>&1; then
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
snapshot > "$base/extension-sources-before.sha256"
cmp "$out/sources.sha256" "$base/extension-sources-before.sha256" || exit 1
ruby - "$out" <<'CHECK'
out=ARGV.fetch(0)
rows=File.readlines(out+'/samples.tsv').drop(1).map{|s|s.split("\t")}
expected=[['cold','1','baseline'],['cold','1','candidate']]+(1..3).flat_map{|i|(i.even? ? %w[candidate baseline] : %w[baseline candidate]).map{|r|['warm',i.to_s,r]}}
abort 'first-three row order/count' unless rows.map{|r|r.first(3)}==expected
hashes=File.readlines(out+'/normalised-hashes.tsv').drop(1).map{|s|s.split("\t")}
golden=%w[baseline candidate].map{|r|[r,File.read(out+'/golden-'+r+'.sha256').strip]}.to_h
abort 'first-three output identities' unless hashes.map{|r|r.first(3)}==expected && hashes.all?{|r|r.fetch(3).strip==golden.fetch(r.fetch(2))}
CHECK
mkdir "$out/first-three"
for file in samples.tsv summary.tsv medians.tsv warm-timings.tsv normalised-hashes.tsv DONE; do
 cp "$out/$file" "$out/first-three/$file"
done
for ((sample=4; sample<=samples; sample++)); do
 order=(baseline candidate)
 if (( sample % 2 == 0 )); then order=(candidate baseline); fi
 for variant in "${order[@]}"; do build warm "$sample" "$variant"; done
done
ruby - "$out" <<'CHECK'
out=ARGV.fetch(0)
%w[samples.tsv normalised-hashes.tsv].each do |name|
 old=File.binread(out+'/first-three/'+name)
 abort 'changed first-three observations' unless File.binread(out+'/'+name).start_with?(old)
end
CHECK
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
shasum -a 256 -c "$base/extension-inputs.sha256" > "$base/extension-inputs-after"
touch "$base/SEVEN-DONE"
