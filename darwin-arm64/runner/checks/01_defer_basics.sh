check_unsupported() {
	local work="$TMP/unsupported" label source fixture obj result
	mkdir -p "$work"
	local -a labels=("multiple output arguments")
	local -a sources=(
		'fn main() int64 { println("left", "right"); ret 0 }'
	)
	for ((i=0; i<${#labels[@]}; i++)); do
		label="${labels[$i]}"; source="${sources[$i]}"
		fixture="$work/${label// /-}.meh"; obj="$work/${label// /-}.o"
		printf '%s\n' "$source" > "$fixture"
		if MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$i-cache" \
			gtimeout -k 5 20 "$MEHC" build "$fixture" -o "$obj" --force >"$work/out" 2>&1; then
			printf 'error: unsupported form was accepted: %s\n' "$label" >&2; return 1
		fi
		if ! grep -q 'error:' "$work/out" || [[ -e "$obj" ]]; then
			printf 'error: unsupported %s did not fail with a diagnostic before object creation\n' "$label" >&2; return 1
		fi
	done
	printf 'unsupported checks: multiple output arguments fail before object creation\n'
}

check_generic_function() {
	local fixture="$DIR/generic_function.meh" backend executable rc work="$TMP/generic-function" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: generic function checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'generic function ok\n' > "$work/expected.stdout"
	printf 'generic function stderr ok\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force --runtime full --static-runtime --static-stdlib --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$backend.build.log" 2>&1; then
			cat "$work/$backend.build.log" >&2; return 1
		fi
		set +e
		"$timeout" 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { printf 'error: %s generic function fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s generic function %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for generic functions (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'generic function check: shared specialisations for integer, string, boolean and float64 values match both backends\n'
}

check_condition_loops() {
	local fixture="$DIR/condition_loops.meh" backend executable rc work="$TMP/condition-loops" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: condition-loop checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'condition loop locals ok\n' > "$work/expected.stdout"
	printf 'condition loop stderr ok\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force --runtime full --static-runtime --static-stdlib --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$backend.build.log" 2>&1; then
			cat "$work/$backend.build.log" >&2; return 1
		fi
		set +e
		"$timeout" 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { printf 'error: %s condition-loop fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s condition-loop %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for condition loops (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn main() int64 {\n\tfor true {\n\t\tvalues:[]chan[chan[int64]] = nil\n\t\tif len(values) != 0 { ret 1 }\n\t\tbreak\n\t}\n\tprintln("condition loop nested channel list ok")\n\tret 0\n}\n' > "$work/nested-channel.meh"
	printf 'condition loop nested channel list ok\n' > "$work/nested-channel.expected"
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/nested-$backend-cache" \
			"$timeout" 60 "$MEHC" build "$work/nested-channel.meh" -o "$work/nested-$backend" --force > "$work/nested-$backend.build.log" 2>&1 || { cat "$work/nested-$backend.build.log" >&2; return 1; }
		"$timeout" 10 "$work/nested-$backend" > "$work/nested-$backend.stdout" 2> "$work/nested-$backend.stderr" || { cat "$work/nested-$backend.stderr" >&2; return 1; }
		cmp -s "$work/nested-channel.expected" "$work/nested-$backend.stdout" && [[ ! -s "$work/nested-$backend.stderr" ]] || return 1
	done
	printf 'condition-loop check: declarations, nested conditions, zero iterations and infinite loops match both backends; nested-channel locals are supported\n'
}

check_range_loop_bounds() {
	local fixture="$DIR/range_loop_bounds.meh" backend executable rc work="$TMP/range-loop-bounds" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: range-loop checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'range bounds ok\n' > "$work/expected.stdout"
	: > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$backend.build.log" 2>&1; then
			cat "$work/$backend.build.log" >&2; return 1
		fi
		set +e
		"$timeout" 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { printf 'error: %s range-loop fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s range-loop %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for range-loop bounds (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'range-loop check: signed and unsigned bounds are reevaluated each iteration, including loop-variable mutation\n'
}

check_basic_defers() {
	local fixture="$DIR/defers.meh" backend executable rc work="$TMP/defers" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: defer checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'defers ok\nmain cleanup ok\n' > "$work/expected.stdout"
	printf 'defer stderr ok\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$backend.build.log" 2>&1; then
			cat "$work/$backend.build.log" >&2; return 1
		fi
		set +e
		"$timeout" 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { printf 'error: %s defer fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s defer %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for defers (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'defer each ok\n' > "$work/each.expected.stdout"
	: > "$work/each.expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/each-$backend"
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/each-$backend-cache" \
			"$timeout" 60 "$MEHC" build "$DIR/defer_each.meh" -o "$executable" --force > "$work/each-$backend.build.log" 2>&1; then
			cat "$work/each-$backend.build.log" >&2; return 1
		fi
		set +e
		"$timeout" 10 "$executable" > "$work/each-$backend.stdout" 2> "$work/each-$backend.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$work/each.expected.stdout" "$work/each-$backend.stdout" ||
			! cmp -s "$work/each.expected.stderr" "$work/each-$backend.stderr"; then
			printf 'error: %s defer each output or status differs\n' "$backend" >&2
			cat "$work/each-$backend.stdout" "$work/each-$backend.stderr" >&2; return 1
		fi
		echo "$rc" > "$work/each-$backend.status"
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/each-darwin-arm64.$suffix" "$work/each-llvm.$suffix" || {
			printf 'error: direct and LLVM differ for defer each (%s)\n' "$suffix" >&2; return 1;
		}
	done
}

check_defer_each_sanitizers() {
	local sanitizer backend executable rc timeout work="$TMP/defer-each-sanitizers" stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: defer each sanitizers require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'defer each ok\n' > "$work/expected.stdout"
	: > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 10 120 "$MEHC" build "$DIR/defer_each.meh" \
				--force --runtime full --stdlib "$stdlib" --static-runtime --static-stdlib \
				"--sanitize=$sanitizer" -o "$executable" > "$work/$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/$backend-$sanitizer.build.log" >&2
				return 1
			fi
			set +e
			"$timeout" -k 10 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: defer each %s/%s output differs or exits %s\n' "$backend" "$sanitizer" "$rc" >&2
				diff -u "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" >&2 || true
				diff -u "$work/expected.stderr" "$work/$backend-$sanitizer.stderr" >&2 || true
				return 1
			fi
		done
		printf 'defer each %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_source_lambda_for_header_shadow_defer() {
	local work="$TMP/source-lambda-for-header-shadow-defer"
	mkdir -p "$work"
	printf 'source lambda for header shadow loop defer ok\n' > "$work/expected.stdout"
	printf 'source lambda for header shadow loop defer stderr ok\n' > "$work/expected.stderr"
	printf 'source lambda for header shadow loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/sanitizer.stderr"
	check_marked_output source_lambda_for_header_shadow_loop_defer "$DIR/source_lambda_for_header_shadow_loop_defer.meh" yes "" \
		"$work/expected.stdout" "$work/expected.stderr" yes
	check_defer_initializer_sanitizers source_lambda_for_header_shadow_loop_defer \
		"$DIR/source_lambda_for_header_shadow_loop_defer.meh" "$work/expected.stdout" "$work/sanitizer.stderr"
}

check_defer_core() {
	check_basic_defers
	check_marked_output conditional_defer_registration "$DIR/conditional_defer_registration.meh" yes "" "" "" yes
	check_marked_output top-level_conditional_defer "$DIR/top_level_conditional_defer.meh" yes "" "" "" yes
	check_marked_output top-level_loop_defers "$DIR/top_level_loop_defers.meh" yes "" "" "" yes
	check_marked_output managed_defer_captures "$DIR/managed_defer_captures.meh" yes "" "" "" yes
	check_marked_output managed_defer_holds "$DIR/managed_defer_holds.meh" yes "" "" "" yes
	check_marked_output defer_match_shadow "$DIR/defer_match_shadow.meh" yes "" "" "" yes
	check_marked_output dynamic_loop_defers "$DIR/dynamic_loop_defers.meh" yes "" "" "" yes
	check_marked_output defer_return "$DIR/defer_return.meh"
	check_verbose_direct "$DIR/defer_return.meh" 0 defer-return 60
	check_inferred_loop_header_defer_capture
}

check_defer_cells() {
	local work="$TMP/defers"
	mkdir -p "$work"
	check_marked_output activation_cells "$DIR/activation_cells.meh" yes "" "" "" yes
	check_marked_output typed_shadow_cells "$DIR/typed_shadow_cells.meh" yes "" "" "" yes
	check_marked_output scalar_defer_cells "$DIR/scalar_defer_cells.meh" yes "" "" "" yes
	check_marked_output managed_defer_cells "$DIR/managed_defer_cells.meh" yes "" "" "" yes
	check_marked_output borrowed_alias_cell "$DIR/borrowed_alias_cell.meh" yes "" "" "" yes
	check_marked_output nested_class_shadow_cell "$DIR/nested_class_shadow_cell.meh" yes "" "" "" yes
	check_error_any_defer_cells
	check_captured_take_cells
	check_explicit_defer_cell_transfers
	check_free_defer_cells
	check_deferred_cell_transfers
	check_managed_defer_cell_errors
}

check_defer_source_lambda_loops() {
	local work="$TMP/defers"
	mkdir -p "$work"
	printf '1\nsource lambda loop defer ok\n7\n' > "$work/source-lambda-loop-defer.stdout"
	printf 'source lambda loop defer stderr ok\n' > "$work/source-lambda-loop-defer.stderr"
	check_marked_output source_lambda_loop_defer "$DIR/source_lambda_loop_defer.meh" yes "" \
		"$work/source-lambda-loop-defer.stdout" "$work/source-lambda-loop-defer.stderr" yes
	printf '9\nsource lambda select loop defer ok\n7\n' > "$work/source-lambda-select-loop-defer.stdout"
	printf 'source lambda select loop defer stderr ok\n' > "$work/source-lambda-select-loop-defer.stderr"
	printf 'source lambda select loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/source-lambda-select-loop-defer-sanitizer.stderr"
	check_marked_output source_lambda_select_loop_defer "$DIR/source_lambda_select_loop_defer.meh" yes "" \
		"$work/source-lambda-select-loop-defer.stdout" "$work/source-lambda-select-loop-defer.stderr" yes
	check_defer_initializer_sanitizers source_lambda_select_loop_defer "$DIR/source_lambda_select_loop_defer.meh" \
		"$work/source-lambda-select-loop-defer.stdout" "$work/source-lambda-select-loop-defer-sanitizer.stderr"
	check_marked_output source_lambda_match_loop_defer "$DIR/source_lambda_match_loop_defer.meh" yes "" "" "" yes
	printf 'source lambda match result binding ok\n12\n' > "$work/source-lambda-match-result-binding.stdout"
	printf 'source lambda match result binding stderr ok\n' > "$work/source-lambda-match-result-binding.stderr"
	printf 'source lambda match result binding stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/source-lambda-match-result-binding-sanitizer.stderr"
	check_marked_output source_lambda_match_result_binding "$DIR/source_lambda_match_result_binding.meh" yes "" \
		"$work/source-lambda-match-result-binding.stdout" "$work/source-lambda-match-result-binding.stderr" yes
	check_defer_initializer_sanitizers source_lambda_match_result_binding "$DIR/source_lambda_match_result_binding.meh" \
		"$work/source-lambda-match-result-binding.stdout" "$work/source-lambda-match-result-binding-sanitizer.stderr"
	check_marked_output source_lambda_snapshot_control "$DIR/source_lambda_snapshot_control.meh" yes "" "" "" yes
}

check_defer_source_lambda_captures() {
	local work="$TMP/defers"
	mkdir -p "$work"
	printf 'source lambda nested loop defer ok\n11\n7\n' > "$work/source-lambda-nested-loop-defer.stdout"
	printf 'source lambda nested loop defer stderr ok\n' > "$work/source-lambda-nested-loop-defer.stderr"
	check_marked_output source_lambda_nested_loop_defer "$DIR/source_lambda_nested_loop_defer.meh" yes "" \
		"$work/source-lambda-nested-loop-defer.stdout" "$work/source-lambda-nested-loop-defer.stderr" yes
	printf 'source lambda nested capture defer ok\n1\n0\n' > "$work/source-lambda-nested-capture-defer.stdout"
	printf 'source lambda nested capture defer stderr ok\n' > "$work/source-lambda-nested-capture-defer.stderr"
	check_marked_output source_lambda_nested_capture_defer "$DIR/source_lambda_nested_capture_defer.meh" yes "" \
		"$work/source-lambda-nested-capture-defer.stdout" "$work/source-lambda-nested-capture-defer.stderr" yes
	printf 'source lambda nested capture defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/source-lambda-nested-capture-defer-sanitizer.stderr"
	check_defer_initializer_sanitizers source_lambda_nested_capture_defer "$DIR/source_lambda_nested_capture_defer.meh" \
		"$work/source-lambda-nested-capture-defer.stdout" "$work/source-lambda-nested-capture-defer-sanitizer.stderr"
	printf '49\nsource lambda nested shadow loop defer ok\n' > "$work/source-lambda-nested-shadow-loop-defer.stdout"
	printf 'source lambda nested shadow loop defer stderr ok\n' > "$work/source-lambda-nested-shadow-loop-defer.stderr"
	printf 'source lambda nested shadow loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/source-lambda-nested-shadow-loop-defer-sanitizer.stderr"
	check_marked_output source_lambda_nested_shadow_loop_defer "$DIR/source_lambda_nested_shadow_loop_defer.meh" yes "" \
		"$work/source-lambda-nested-shadow-loop-defer.stdout" "$work/source-lambda-nested-shadow-loop-defer.stderr" yes
	check_defer_initializer_sanitizers source_lambda_nested_shadow_loop_defer "$DIR/source_lambda_nested_shadow_loop_defer.meh" \
		"$work/source-lambda-nested-shadow-loop-defer.stdout" "$work/source-lambda-nested-shadow-loop-defer-sanitizer.stderr"
	check_source_lambda_for_header_shadow_defer
}

check_defer_source_lambda_special_cases() {
	local work="$TMP/defers"
	mkdir -p "$work"
	printf 'source lambda multi-assignment loop defer ok\n9\n' > "$work/source-lambda-multiassign-loop-defer.stdout"
	printf 'source lambda multi-assignment loop defer stderr ok\n' > "$work/source-lambda-multiassign-loop-defer.stderr"
	check_marked_output source_lambda_multiassign_loop_defer "$DIR/source_lambda_multiassign_loop_defer.meh" yes "" \
		"$work/source-lambda-multiassign-loop-defer.stdout" "$work/source-lambda-multiassign-loop-defer.stderr" yes
	check_source_lambda_multiassign_loop_defer_sanitizers
	check_marked_output source_lambda_variant_parameter "$DIR/source_lambda_variant_parameter.meh" yes "" "" "" yes
	check_source_lambda_variant_parameter_sanitizers
	check_marked_output source_lambda_error_loop_defer "$DIR/source_lambda_error_loop_defer.meh" yes "" "" "" yes
	check_source_lambda_error_loop_defer_sanitizers
	check_marked_output manual_deferred_context "$DIR/manual_deferred_context.meh" yes "" "" "" yes
	check_marked_output unsafe_deferred_raw "$DIR/unsafe_deferred_raw.meh" yes "" "" "" yes
	check_defer_generated_names
	check_defer_callback_context_errors
}

check_defer_scalar_initializers() {
	check_scalar_defer_cell_eligibility
	check_scalar_parameter_defer_cells
	check_inferred_name_defer_cells
	check_defer_scalar_expression_cells
}

check_defer_callable_initializers() {
	check_defer_call_initializer_cells
	check_defer_method_initializer_cells
	check_defer_function_value_initializers
	check_defer_function_field_initializers
	check_defer_receiver_initializer_cells
}

check_defer_each_nested_capture() {
	local work="$TMP/defers" backend output rc expected_capture_location timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	printf 'fn record(value:string) {}\nfn main() int64 {\n\tfor i = 0; i < 1; i += 1 {\n\t\tif true {\n\t\t\tlocal = "nested"\n\t\t\tdefer each record(local)\n\t\t}\n\t}\n\tret 0\n}\n' > "$work/block-local-each.meh"
	for backend in darwin-arm64 llvm; do
		local expected_capture_error
		if [[ "$backend" == darwin-arm64 ]]; then
			expected_capture_error='cannot capture a nested block local in defer each'
			expected_capture_location="$work/block-local-each.meh:6"
		else
			expected_capture_error='defer each cannot capture a nested block local'
			expected_capture_location='at line 6'
		fi
		set +e
		if [[ "$backend" == darwin-arm64 ]]; then
			output="$work/block-local-$backend.o"
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/block-local-$backend-cache" \
				"$timeout" 60 "$MEHC" build "$work/block-local-each.meh" -o "$output" --force > "$work/block-local-$backend.log" 2>&1
		else
			output="$work/block-local-$backend.ll"
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/block-local-$backend-cache" \
				"$timeout" 60 "$MEHC" emit-ir "$work/block-local-each.meh" -o "$output" --force > "$work/block-local-$backend.log" 2>&1
		fi
		rc=$?
		set -e
		if (( rc == 0 || rc == 124 )) || [[ -e "$output" ]] ||
			! grep -Fq "$expected_capture_error" "$work/block-local-$backend.log" ||
			! grep -Fq "$expected_capture_location" "$work/block-local-$backend.log"; then
			printf 'error: %s nested-block-local defer each failed without a prompt source-labelled diagnostic\n' "$backend" >&2
			cat "$work/block-local-$backend.log" >&2; return 1
		fi
	done
	check_defer_each_sanitizers
	printf 'defer check: reverse cleanup order, late arguments, early returns, void fallthrough and per-iteration break/continue/return match both backends; parent-scope conditional registrations run only when reached\n'
}

check_dynamic_loop_defers() {
	check_marked_output dynamic_loop_defers "$DIR/dynamic_loop_defers.meh" yes "" "" "" yes
	printf 'dynamic loop defer match ok\n' > "$TMP/dynamic-loop-defer-match.stdout"
	: > "$TMP/dynamic-loop-defer-match.stderr"
	check_marked_output dynamic_loop_defer_match "$DIR/dynamic_loop_defer_unsupported_match.meh" no "" \
		"$TMP/dynamic-loop-defer-match.stdout" "$TMP/dynamic-loop-defer-match.stderr" yes
}

check_source_lambda_error_loop_defer_sanitizers() {
	local work="$TMP/source-lambda-error-loop-defer-sanitizers" sanitizer backend executable rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: source-lambda error checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'source lambda error loop defer ok\n' > "$work/expected.stdout"
	printf 'source lambda error loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$DIR/source_lambda_error_loop_defer.meh" --force --runtime full \
				--stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib \
				"--sanitize=$sanitizer" -o "$executable" > "$work/$backend-$sanitizer.log" 2>&1; then
				cat "$work/$backend-$sanitizer.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" \
				2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s source-lambda error %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'source-lambda error loop defer %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_source_lambda_multiassign_loop_defer_sanitizers() {
	local work="$TMP/source-lambda-multiassign-loop-defer-sanitizers" sanitizer backend executable rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: source-lambda multi-assignment checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'source lambda multi-assignment loop defer ok\n9\n' > "$work/expected.stdout"
	printf 'source lambda multi-assignment loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$DIR/source_lambda_multiassign_loop_defer.meh" --force --runtime full \
				--stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib \
				"--sanitize=$sanitizer" -o "$executable" > "$work/$backend-$sanitizer.log" 2>&1; then
				cat "$work/$backend-$sanitizer.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" \
				2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s source-lambda multi-assignment %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'source-lambda multi-assignment loop defer %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_source_lambda_variant_parameter_sanitizers() {
	local work="$TMP/source-lambda-variant-parameter-sanitizers" sanitizer backend executable rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: source-lambda variant checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'source lambda variant parameter ok\n' > "$work/expected.stdout"
	printf 'source lambda variant parameter stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$DIR/source_lambda_variant_parameter.meh" --force --runtime full \
				--stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib \
				"--sanitize=$sanitizer" -o "$executable" > "$work/$backend-$sanitizer.log" 2>&1; then
				cat "$work/$backend-$sanitizer.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s source-lambda variant %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'source-lambda variant parameter %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_deferred_flow_analysis() {
	local label backend fixture expected rc work="$TMP/deferred-flow-analysis"
	mkdir -p "$work"
	# Privileged raw-return probes validate analysis only; never execute them.
	if ! driver_env gtimeout -k 5 60 "$MEHC" check "$DIR/deferred_flow_return_control.meh" > "$work/control.log" 2>&1; then
		cat "$work/control.log" >&2; return 1
	fi
	for label in raw_argument raw_result body_return; do
		fixture="$DIR/deferred_${label}_negative.meh"
		case "$label" in
			raw_argument) expected='requires int64, got string' ;;
			raw_result) expected='return value 1 must be int64, got string' ;;
			body_return) expected='must return 1 values' ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				gtimeout -k 5 60 "$MEHC" build "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$work/$label-$backend" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Eq "$(basename "$fixture"):[0-9]+:[0-9]+" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	printf 'deferred flow analysis: registration preserves later statement and return checks on both backends\n'
}

check_inferred_loop_header_defer_capture() {
	check_marked_output inferred_loop_header_defer "$DIR/inferred_loop_header_defer.meh" yes "" "" "" yes
	check_marked_output inferred_boolean_loop_header_defer "$DIR/inferred_boolean_loop_header_defer.meh" yes "" "" "" yes
}

check_error_any_defer_cells() {
	check_marked_output error_any_defer_cells "$DIR/error_any_defer_cells.meh" yes "" "" "" yes
	check_marked_output defer_nullable_error_parameter_cells "$DIR/defer_nullable_error_parameter_cells.meh" yes "" "" "" yes
	check_defer_nullable_error_parameter_sanitizers
	check_marked_output defer_take_nullable_error_parameter_cells "$DIR/defer_take_nullable_error_parameter_cells.meh" yes "" "" "" yes
	check_defer_take_nullable_error_parameter_sanitizers
}

check_defer_nullable_error_parameter_sanitizers() {
	local fixture="$DIR/defer_nullable_error_parameter_cells.meh" work="$TMP/defer-nullable-error-sanitizers"
	local timeout backend sanitizer executable rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: nullable error defer checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'defer nullable error parameter cells ok\n' > "$work/expected.stdout"
	printf 'defer nullable error parameter cells stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$fixture" --force --runtime full \
				--stdlib "$MEH_COMPILER_ROOT/stdlib" --static-runtime --static-stdlib "--sanitize=$sanitizer" \
				-o "$executable" > "$work/$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" \
				2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s nullable error defer %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'nullable error parameter defer %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_defer_take_nullable_error_parameter_sanitizers() {
	local fixture="$DIR/defer_take_nullable_error_parameter_cells.meh" work="$TMP/defer-take-nullable-error-sanitizers"
	local timeout backend sanitizer executable rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: take nullable error defer checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'defer take nullable error parameter cells ok\n' > "$work/expected.stdout"
	printf 'defer take nullable error parameter cells stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$fixture" --force --runtime full \
				--stdlib "$MEH_COMPILER_ROOT/stdlib" --static-runtime --static-stdlib "--sanitize=$sanitizer" \
				-o "$executable" > "$work/$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" \
				2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s take nullable error defer %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'take nullable error parameter defer %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_captured_take_cells() {
	check_marked_output captured_take_cells "$DIR/captured_take_cells.meh" yes "" "" "" yes
	printf 'captured take cell ok\n' > "$TMP/captured-take-callback.stdout"
	printf 'captured take cell stderr ok\n' > "$TMP/captured-take-callback.stderr"
	check_marked_output captured_take_callback "$DIR/captured_take_callback.meh" yes "" "$TMP/captured-take-callback.stdout" "$TMP/captured-take-callback.stderr" yes
}

check_explicit_defer_cell_transfers() {
	check_marked_output explicit_cell_transfers "$DIR/explicit_cell_transfers.meh" yes "" "" "" yes
	check_marked_output explicit_scalar_cells "$DIR/explicit_scalar_cells.meh" yes "" "" "" yes
	check_owning_borrow_result_cells
}

check_owning_borrow_result_cells() {
	check_marked_output owning_borrow_result_cells "$DIR/owning_borrow_result_cells.meh" yes "" "" "" yes
}

check_free_defer_cells() {
	check_marked_output free_capture_cells "$DIR/free_capture_cells.meh" yes "" "" "" yes
}

check_deferred_cell_transfers() {
	check_deferred_managed_cells
	check_deferred_scalar_cells
	check_deferred_cell_frees
}

check_deferred_managed_cells() {
	check_marked_output managed_callback_transfers "$DIR/managed_callback_transfers.meh" yes "" "" "" yes
}

check_deferred_scalar_cells() {
	check_marked_output scalar_callback_transfers "$DIR/scalar_callback_transfers.meh" yes "" "" "" yes
	check_marked_output high_bit_scalar_callback "$DIR/high_bit_scalar_callback.meh" yes "" "" "" yes
	check_deferred_nullable_string_cells
	check_deferred_nullable_list_cells
	check_marked_output defer_nullable_class_cells "$DIR/defer_nullable_class_cells.meh" yes "" "" "" yes
	check_deferred_nullable_class_sanitizers
}

check_deferred_nullable_class_sanitizers() {
	local work="$TMP/defer-nullable-class-sanitizers" timeout backend sanitizer executable rc stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: nullable class defer checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'defer nullable class cells ok\n' > "$work/expected.stdout"
	printf 'defer nullable class cells stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 10 120 "$MEHC" build "$DIR/defer_nullable_class_cells.meh" --force --runtime full \
				--stdlib "$stdlib" --static-runtime --static-stdlib "--sanitize=$sanitizer" -o "$executable" \
				> "$work/$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 10 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s nullable class defer %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				diff -u "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" >&2 || true
				diff -u "$work/expected.stderr" "$work/$backend-$sanitizer.stderr" >&2 || true
				return 1
			fi
		done
		printf 'nullable class defer %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_deferred_nullable_list_cells() {
	local work="$TMP/defer-nullable-list-cells" timeout backend sanitizer executable rc stdlib runtime_unavailable=false
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: nullable list defer checks require timeout or gtimeout\n' >&2; return 1; }
	stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/check-$backend-cache" \
			"$timeout" -k 5 60 "$MEHC" check "$DIR/defer_nullable_list_cells.meh" --stdlib "$stdlib" \
			> "$work/check-$backend.log" 2>&1; then
			cat "$work/check-$backend.log" >&2; return 1
		fi
	done
	if ! driver_env MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$DIR/defer_nullable_list_cells.meh" --stdlib "$stdlib" --force \
		-o "$work/direct.o" > "$work/object.log" 2>&1; then
		cat "$work/object.log" >&2; return 1
	fi
	printf 'deferred nullable list cells ok\n' > "$work/expected.stdout"
	printf 'deferred nullable list cells stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/runtime-$backend-cache" \
			"$timeout" -k 5 120 "$MEHC" build "$DIR/defer_nullable_list_cells.meh" --force --runtime full \
			--stdlib "$stdlib" --static-runtime --static-stdlib -o "$executable" > "$work/runtime-$backend.log" 2>&1; then
			if grep -Fq 'SecBridge.h' "$work/runtime-$backend.log"; then
				runtime_unavailable=true
				continue
			fi
			cat "$work/runtime-$backend.log" >&2; return 1
		fi
		set +e
		MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend.stdout" || ! cmp -s "$work/expected.stderr" "$work/$backend.stderr"; then
			printf 'error: %s nullable list defer output, status or leak report differs\n' "$backend" >&2
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; return 1
		fi
	done
	if [[ "$runtime_unavailable" == true ]]; then
		printf 'deferred nullable list cells: paired checks and direct object passed; runtime/leak/sanitizer checks skipped because SecBridge.h is unavailable\n'
		return 0
	fi
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$DIR/defer_nullable_list_cells.meh" --force --runtime full \
				--stdlib "$stdlib" --static-runtime --static-stdlib "--sanitize=$sanitizer" -o "$executable" \
				> "$work/$backend-$sanitizer.log" 2>&1; then
				if grep -Fq 'SecBridge.h' "$work/$backend-$sanitizer.log"; then
					printf 'deferred nullable list cells: sanitizer checks skipped because SecBridge.h is unavailable\n'
					return 0
				fi
				cat "$work/$backend-$sanitizer.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || ! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s nullable list defer %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'deferred nullable list cells %s sanitizer passed on both backends\n' "$sanitizer"
	done
	printf 'deferred nullable list cells passed paired checks, object, runtime, leak and sanitizer checks\n'
}

check_deferred_nullable_string_cells() {
	local work="$TMP/defer-nullable-string-cells" timeout stdlib backend sanitizer executable rc runtime_unavailable=false
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: nullable string defer checks require timeout or gtimeout\n' >&2; return 1; }
	stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/check-$backend-cache" \
			"$timeout" -k 5 60 "$MEHC" check "$DIR/defer_nullable_string_cells.meh" --stdlib "$stdlib" \
			> "$work/check-$backend.log" 2>&1; then
			cat "$work/check-$backend.log" >&2; return 1
		fi
	done
	printf 'value\n' > "$work/nullable-any.stdout"
	printf 'defer nullable any cells stderr ok\n' > "$work/nullable-any.stderr"
	printf 'defer nullable any cells stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/nullable-any-sanitizer.stderr"
	check_marked_output defer_nullable_any_cells "$DIR/defer_nullable_any_cells.meh" yes "" \
		"$work/nullable-any.stdout" "$work/nullable-any.stderr" yes
	check_defer_initializer_sanitizers defer_nullable_any_cells "$DIR/defer_nullable_any_cells.meh" \
		"$work/nullable-any.stdout" "$work/nullable-any-sanitizer.stderr"
	if ! driver_env MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/object-direct-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$DIR/defer_nullable_string_cells.meh" --stdlib "$stdlib" --force \
		-o "$work/direct.o" > "$work/object-direct.log" 2>&1; then
		cat "$work/object-direct.log" >&2; return 1
	fi
	if ! driver_env MEH_BACKEND=llvm MEH_CACHE_DIR="$work/ir-llvm-cache" \
		"$timeout" -k 5 60 "$MEHC" emit-ir "$DIR/defer_nullable_string_cells.meh" --stdlib "$stdlib" --force \
		-o "$work/main.ll" > "$work/ir-llvm.log" 2>&1; then
		cat "$work/ir-llvm.log" >&2; return 1
	fi
	if ! "$OPT" '--passes=globaldce,default<O2>' "$work/main.ll" -o "$work/main.bc" > "$work/opt.log" 2>&1 ||
		! "$LLC" -filetype=obj -O2 -relocation-model=pic "--mtriple=$TRIPLE" "$work/main.bc" -o "$work/llvm.o" > "$work/llc.log" 2>&1; then
		cat "$work/opt.log" "$work/llc.log" >&2; return 1
	fi
	printf 'deferred nullable string cells ok\n' > "$work/expected.stdout"
	printf 'deferred nullable string cells stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/runtime-$backend-cache" \
			"$timeout" -k 5 120 "$MEHC" build "$DIR/defer_nullable_string_cells.meh" --force --runtime full \
			--stdlib "$stdlib" --static-runtime --static-stdlib -o "$executable" > "$work/runtime-$backend.log" 2>&1; then
			if grep -Fq 'SecBridge.h' "$work/runtime-$backend.log"; then
				runtime_unavailable=true
				continue
			fi
			cat "$work/runtime-$backend.log" >&2; return 1
		fi
	done
	if [[ "$runtime_unavailable" == true ]]; then
		printf 'deferred nullable string cells: paired checks and objects passed; runtime/leak/sanitizer checks skipped because SecBridge.h is unavailable\n'
		return 0
	fi
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		set +e
		MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend.stdout" || ! cmp -s "$work/expected.stderr" "$work/$backend.stderr"; then
			printf 'error: %s nullable string defer output, status or leak report differs\n' "$backend" >&2
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; return 1
		fi
	done
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$DIR/defer_nullable_string_cells.meh" --force --runtime full \
				--stdlib "$stdlib" --static-runtime --static-stdlib "--sanitize=$sanitizer" -o "$executable" \
				> "$work/$backend-$sanitizer.log" 2>&1; then
				if grep -Fq 'SecBridge.h' "$work/$backend-$sanitizer.log"; then
					printf 'deferred nullable string cells: sanitizer checks skipped because SecBridge.h is unavailable\n'
					return 0
				fi
				cat "$work/$backend-$sanitizer.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || ! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s nullable string defer %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'deferred nullable string cells %s sanitizer passed on both backends\n' "$sanitizer"
	done
	printf 'deferred nullable string cells passed paired checks, objects, runtime, leak and sanitizer checks\n'
}

check_scalar_parameter_defer_cells() {
	local work="$TMP/scalar-parameter-defer-errors" label backend fixture expected rc
	mkdir -p "$work"
	printf 'scalar parameter defer cells ok\n' > "$work/mutation.stdout"
	printf 'scalar parameter defer cells stderr ok\n' > "$work/mutation.stderr"
	check_marked_output scalar_parameter_defer_cells "$DIR/scalar_parameter_defer_cells.meh" yes "" "" "" yes
	check_marked_output scalar_parameter_defer_mutation "$DIR/scalar_parameter_defer_mutation.meh" yes "" "$work/mutation.stdout" "$work/mutation.stderr" yes
	check_marked_output mod_global_defer_store "$DIR/mod_global_defer_store.meh" yes "" "" "" yes
	for label in move redeclaration; do
		fixture="$DIR/scalar_parameter_defer_${label}_negative.meh"
		if [[ "$label" == move ]]; then expected="use of moved value 'value'"; else expected="cannot redeclare 'value' in the same scope"; fi
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				gtimeout -k 5 60 "$MEHC" build "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$work/$label-$backend" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Fq "$fixture:6" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	printf 'scalar parameter defer check: callback writes, shadows and source-labelled transfer/redeclaration errors match both backends\n'
}

check_inferred_name_defer_cells() {
	local work="$TMP/inferred-name-defer-cells" label backend fixture expected line rc
	mkdir -p "$work"
	printf 'deferred=1:52:112\ndeferred=0:53:165\ndeferred=1:52:112\ndeferred=0:53:165\ninferred numeric name cells ok\n' > "$work/numeric.stdout"
	printf 'deferred=true:false\ndeferred=false:true\ninferred bool name cells ok\n' > "$work/bool.stdout"
	check_marked_output inferred_alias_defer_cells "$DIR/inferred_alias_defer_cells.meh" yes "" "" "" yes
	check_marked_output inferred_numeric_name_cells "$DIR/inferred_numeric_name_cells.meh" yes "" "$work/numeric.stdout" "" yes
	check_marked_output inferred_bool_name_cells "$DIR/inferred_bool_name_cells.meh" yes "" "$work/bool.stdout" "" yes
	for label in move_read incompatible_reassign same_scope_redecl; do
		fixture="$DIR/inferred_alias_${label}_negative.meh"
		line=7
		case "$label" in
			move_read) expected="use of moved value 'value'"; line=8 ;;
			incompatible_reassign) expected='cannot assign string to int64' ;;
			same_scope_redecl) expected="cannot redeclare 'value' in the same scope" ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Fq "$fixture:$line" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	printf 'inferred name defer check: resolved scalar aliases preserve repeated callbacks and source diagnostics\n'
}

check_defer_scalar_expression_cells() {
	local work="$TMP/defer-scalar-expression-cells" label backend fixture expected line rc
	mkdir -p "$work"
	printf 'deferred=50\ndeferred=60\nliteral defer ok\n' > "$work/literal.stdout"
	printf 'deferred=80\ndeferred=90\nexpression defer ok\n' > "$work/expression.stdout"
	printf 'deferred=11:22\ndeferred=12:24\nimported name defer ok\n' > "$work/imported.stdout"
	check_marked_output defer_scalar_expression_cells "$DIR/defer_scalar_expression_cells.meh" yes "" "" "" yes
	check_defer_literal_width_cells
	check_marked_output literal_defer "$DIR/literal_defer_cells.meh" yes "" "$work/literal.stdout" "" yes
	check_marked_output expression_defer "$DIR/expression_defer_cells.meh" yes "" "$work/expression.stdout" "" yes
	check_marked_output imported_name_defer "$DIR/inferred_scalar_imports/main.meh" yes "" "$work/imported.stdout" "" yes
	for label in unary float_bitwise float_modulo mixed_signedness_main; do
		fixture="$DIR/inferred_scalar_${label}_negative.meh"
		line=6
		case "$label" in
			unary) expected='operator ! requires bool, got int64' ;;
			float_bitwise) expected='bitwise operators require integer operands, got float64 and int64' ;;
			float_modulo) expected='modulo requires integer operands' ;;
			mixed_signedness_main) expected="cannot mix signed and unsigned operands in '+'"; line=9 ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Fq "$fixture:$line" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	printf 'scalar expression defer check: literal, expression and imported initialisers preserve every callback and source diagnostics\n'
}
