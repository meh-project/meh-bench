build() {
	local state="$1" sample="$2" variant="$3"
	local prefix="$out/$state-$sample-$variant" executable="$out/mehc"
	# Each builder keeps its own dependency keys, but both see the same absolute
	# cache path: runtime diagnostic source paths must remain identical.
	if [ -d "$out/cache-$variant" ]; then mv "$out/cache-$variant" "$out/cache"; fi
	echo "$state $sample $variant: building"
	if ! gtimeout -k 5 180 /usr/bin/time -l -o "$prefix.resources" "$out/builders/$variant" build "$ROOT/mehc" \
		--stdlib "$ROOT/stdlib" --runtime full --static-runtime --static-stdlib \
		-Obalanced --force -o "$executable" >"$prefix.log" 2>&1; then
		cat "$prefix.log" >&2
		return 1
	fi
	if [ "$state" = cold ] && [ "$sample" = 1 ]; then cp "$executable" "$out/outputs/$variant"; fi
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
	if [ "$state" = cold ] && [ "$sample" = 1 ] && { [ "$variant" = baseline ] || [ "$output_policy" = per-builder ]; }; then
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

