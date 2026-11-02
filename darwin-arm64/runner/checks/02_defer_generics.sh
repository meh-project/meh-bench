check_defer_call_initializer_cells() {
	local work="$TMP/defer-call-initializer-cells" label backend fixture expected line rc
	mkdir -p "$work"
	printf 'deferred=50\ndeferred=60\nnamed call initializer defer ok\n' > "$work/named.stdout"
	printf 'deferred=60\ndeferred=70\nimported call initializer defer ok\n' > "$work/imported.stdout"
	printf 'deferred=60\ndeferred=70\nqualified imported call initializer defer ok\n' > "$work/qualified.stdout"
	check_marked_output defer_call_initializer_cells "$DIR/defer_call_initializer_cells.meh" yes "" "" "" yes
	check_marked_output named_call_initializer_defer "$DIR/named_call_initializer_defer.meh" yes "" "$work/named.stdout" "" yes
	check_marked_output imported_call_initializer_defer "$DIR/defer_call_imports/main.meh" yes "" "$work/imported.stdout" "" yes
	check_marked_output qualified_imported_call_initializer_defer "$DIR/defer_call_qualified/main.meh" yes "" "$work/qualified.stdout" "" yes
	for label in argument inc-unqualified inc-private inc-shadow; do
		fixture="$DIR/defer_call_$label/main.meh"
		line=5
		case "$label" in
			argument) fixture="$DIR/defer_call_argument_negative.meh"; expected="argument 1 to function 'makeInitialValue' requires int64, got string" ;;
			inc-unqualified) expected="cannot call 'MakeInitialValue' unqualified: module 'provider' was imported with @inc" ;;
			inc-private) expected="cannot call 'privateInitialValue' from module 'main': lowercase functions are private" ;;
			inc-shadow) expected='cannot call method on non-struct type int64'; line=6 ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Fq "$fixture:$line" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
			if [[ "$label" == argument ]]; then
				[[ "$(grep -Fc 'error:' "$work/$label-$backend.log")" == 1 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
			fi
		done
	done
	printf 'call initializer defer check: concrete scalar calls preserve every callback, argument evaluation and source diagnostics\n'
}

check_defer_method_initializer_cells() {
	check_marked_output defer_method_initializer_cells "$DIR/defer_method_initializer_cells.meh" yes "" "" "" yes
	check_marked_output defer_typed_method_results "$DIR/defer_typed_method_results.meh" yes "" "" "" yes
	check_marked_output defer_interface_method_result "$DIR/defer_interface_method_result.meh" yes "" "" "" yes
	check_defer_method_initializer_diagnostics
	printf 'method initializer defer check: resolved class/interface results preserve callbacks, argument evaluation and source diagnostics\n'
}

check_defer_method_initializer_diagnostics() {
	local work="$TMP/defer-method-initializer-cells" label backend fixture expected line rc
	mkdir -p "$work"
	for label in wrong-arg wrong-arity missing-method non-struct deinit missing-namespace receiver-module-shadow callable-field; do
		fixture="$DIR/defer_method_$label/main.meh"
		line=6
		case "$label" in
			wrong-arg) expected="argument 1 to method 'Read' requires int64, got string" ;;
			wrong-arity) expected="wrong number of arguments to method 'Read'" ;;
			missing-method) expected="struct MethodReceiver has no method 'Missing'" ;;
			non-struct) expected='cannot call method on non-struct type int64'; line=5 ;;
			deinit) expected='deinit methods are called by the runtime and cannot be invoked directly' ;;
			missing-namespace) expected="unknown function 'provider.Read'"; line=10 ;;
			*) expected='' ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			if [[ -z "$expected" ]]; then
				[[ "$rc" == 0 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
			else
				[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
					grep -Fq "$fixture:$line" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
			fi
			if [[ "$label" == wrong-arg ]]; then
				[[ "$(grep -Fc 'error:' "$work/$label-$backend.log")" == 1 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
			fi
		done
	done
	printf 'method initializer diagnostics: resolved receivers preserve argument, namespace and callable-field checks\n'
}

check_defer_function_value_initializers() {
	local work="$TMP/defer-function-value-initializers"
	mkdir -p "$work"
	printf 'deferred=70\ndeferred=80\nindirect local call initializer defer ok\n' > "$work/inferred.stdout"
	printf 'deferred=90\ndeferred=100\ntyped local callback initializer ok\n' > "$work/typed.stdout"
	printf 'deferred=110\ndeferred=120\nparenthesized callback initializer ok\n' > "$work/parenthesized.stdout"
	printf 'deferred=100\ndeferred=110\nglobal deferred callback clear ok\n' > "$work/global.stdout"
	printf 'global deferred callback clear stderr ok\n' > "$work/global.stderr"
	check_marked_output defer_function_value_initializers "$DIR/defer_function_value_initializers.meh" yes "" "" "" yes
	check_marked_output indirect_local_call_initializer_defer "$DIR/indirect_local_call_initializer_defer.meh" yes "" "$work/inferred.stdout" "" yes
	check_marked_output typed_local_callback_initializer "$DIR/typed_local_callback_initializer.meh" yes "" "$work/typed.stdout" "" yes
	check_marked_output parenthesized_callback_initializer "$DIR/parenthesized_callback_initializer.meh" yes "" "$work/parenthesized.stdout" "" yes
	check_marked_output global_deferred_callback_clear "$DIR/function_initializer_global_indirect/main.meh" yes "" "$work/global.stdout" "" yes
	check_marked_output global_named_callback_initializer "$DIR/function_initializer_global_named/main.meh" yes "" "$work/global.stdout" "$work/global.stderr" yes
	check_defer_function_value_initializer_diagnostics
	printf 'function value initializer defer check: resolved callbacks preserve argument evaluation, repeated writes and scalar widths\n'
}

check_defer_function_value_initializer_diagnostics() {
	local work="$TMP/defer-function-value-initializers" label backend fixture expected line rc
	mkdir -p "$work"
	for label in shadow-function shadow-numeric shadow-move shadow-noncallable wrong-arity-local wrong-arity-global wrong-argument-global parenthesized-bad-arg; do
		fixture="$DIR/defer_function_$label/main.meh"
		line=6
		expected='argument 1 to function value requires int64, got string'
		case "$label" in
			shadow-function|wrong-argument-global) line=7 ;;
			shadow-move) expected='move() accepts one variable argument' ;;
			shadow-noncallable) expected='cannot call a value of type int64; a function value is required' ;;
			wrong-arity-local) expected='wrong number of arguments to function value; expected 1, got 0' ;;
			wrong-arity-global) expected='wrong number of arguments to function value; expected 1, got 0'; line=7 ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Fq "$fixture:$line" "$work/$label-$backend.log" && \
				[[ "$(grep -Fc 'error:' "$work/$label-$backend.log")" == 1 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	printf 'function value initializer diagnostics: callback shadows, early builtins and argument checks retain single source-labelled errors\n'
}

check_defer_function_field_initializers() {
	local work="$TMP/defer-function-field-initializers"
	mkdir -p "$work"
	printf 'B=1002\nA=10021\nplain struct callback defer ok\n' > "$work/plain.stdout"
	printf 'plain struct callback defer stderr ok\n' > "$work/plain.stderr"
	check_marked_output defer_function_field_initializers "$DIR/defer_function_field_initializers.meh" yes "" "" "" yes
	check_marked_output plain_struct_callback_defer "$DIR/plain_struct_callback_defer.meh" yes "" "$work/plain.stdout" "$work/plain.stderr" yes
	check_defer_function_field_initializer_diagnostics
	printf 'function field initializer defer check: scalar callback results preserve widths, repeated writes and argument evaluation\n'
}

check_defer_function_field_initializer_diagnostics() {
	local work="$TMP/defer-function-field-initializers" label backend fixture expected rc
	mkdir -p "$work"
	for label in field-wrong-arg field-wrong-arity field-method-precedence noncallable-field-method receiver-module-shadow plain-struct-function-field; do
		fixture="$DIR/defer_callback_$label/main.meh"
		expected=''
		case "$label" in
			field-wrong-arg) expected='argument 1 to function value requires int64, got string' ;;
			field-wrong-arity) expected='wrong number of arguments to function value; expected 1, got 0' ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			if [[ -z "$expected" ]]; then
				[[ "$rc" == 0 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
			else
				[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
					grep -Fq "$fixture:8" "$work/$label-$backend.log" && \
					[[ "$(grep -Fc 'error:' "$work/$label-$backend.log")" == 1 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
			fi
		done
	done
	printf 'function field initializer diagnostics: callback fields preserve method precedence, receiver shadows and source-labelled errors\n'
}

check_defer_receiver_initializer_cells() {
	local work="$TMP/defer-receiver-initializers"
	mkdir -p "$work"
	printf 'grouped=101\ngrouped=102\ngrouped receiver method defer ok\n' > "$work/grouped.stdout"
	printf 'grouped receiver method defer stderr ok\n' > "$work/grouped.stderr"
	printf 'returned=110\nreturned=120\ncall return receiver method defer ok\n' > "$work/returned.stdout"
	printf 'call return receiver method defer stderr ok\n' > "$work/returned.stderr"
	check_marked_output defer_parenthesized_field_call "$DIR/defer_parenthesized_field_calls.meh" yes "" "" "" yes
	check_marked_output defer_chained_field_call "$DIR/defer_chained_field_calls.meh" yes "" "" "" yes
	check_marked_output grouped_receiver_method_defer "$DIR/defer_grouped_method_receiver.meh" yes "" "$work/grouped.stdout" "$work/grouped.stderr" yes
	check_marked_output call_return_receiver_method_defer "$DIR/defer_call_result_receiver.meh" yes "" "$work/returned.stdout" "$work/returned.stderr" yes
	check_marked_output manual_computed_receiver_defers "$DIR/manual_computed_receiver_defers.meh" yes "" "" "" yes
	check_defer_receiver_initializer_diagnostics
	printf 'receiver initializer defer check: grouped callbacks and chained field receivers preserve every registration and late write\n'
}

check_defer_receiver_initializer_diagnostics() {
	local work="$TMP/defer-receiver-initializers" label backend fixture expected line rc
	mkdir -p "$work"
	for label in grouped-wrong-arg grouped-wrong-arity nested-wrong-arg nested-wrong-arity missing-field nonstruct-intermediate namespace-shadow nullable-receiver; do
		fixture="$DIR/defer_receiver_$label/main.meh"
		expected=''
		line=8
		case "$label" in
			grouped-wrong-arg|nested-wrong-arg) expected='argument 1 to function value requires int64, got string' ;;
			grouped-wrong-arity|nested-wrong-arity) expected='wrong number of arguments to function value; expected 1, got 0' ;;
			missing-field) expected="struct CallbackInner has no method 'callback'"; line=7 ;;
			nonstruct-intermediate) expected='cannot call method on non-struct type int64'; line=6 ;;
			nullable-receiver) expected='possibly-nil struct NullableCallbackOwner requires a nil check'; line=6 ;;
		esac
		for backend in darwin-arm64 llvm; do
			local options=(check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib")
			if [[ "$label" == nullable-receiver ]]; then options+=(--nil); fi
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" "${options[@]}" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			if [[ -z "$expected" ]]; then
				[[ "$rc" == 0 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
			else
				[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
					grep -Fq "$fixture:$line" "$work/$label-$backend.log" && \
					[[ "$(grep -Fc 'error:' "$work/$label-$backend.log")" == 1 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
			fi
		done
	done
	printf 'receiver initializer diagnostics: grouped/nested argument, missing-field, nil and namespace checks retain source labels\n'
}

check_defer_generic_result_match_string_list() {
	local expected_stdout="$TMP/generic-result-match-string-list.stdout" expected_stderr="$TMP/generic-result-match-string-list.stderr"
	printf 'fallback\nok\nok!\ngeneric result match string-list defer ok\n' > "$expected_stdout"
	printf 'generic result match string-list defer stderr ok\n' > "$expected_stderr"
	check_marked_output generic_result_match_string_list_defer_initializers "$DIR/defer_generic_result_match_string_list.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'generic result match string-list defer stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/generic-result-match-string-list-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_result_match_string_list_defer_initializers \
		"$DIR/defer_generic_result_match_string_list.meh" "$expected_stdout" \
		"$TMP/generic-result-match-string-list-sanitizer.stderr"
}

check_defer_generic_result_match_interface_list() {
	local expected_stdout="$TMP/generic-result-match-interface-list.stdout" expected_stderr="$TMP/generic-result-match-interface-list.stderr"
	printf '99\n1\ngeneric result match interface-list defer ok\n' > "$expected_stdout"
	printf 'generic result match interface-list defer stderr ok\n' > "$expected_stderr"
	check_marked_output generic_result_match_interface_list_defer_initializers "$DIR/defer_generic_result_match_interface_list.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'generic result match interface-list defer stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/generic-result-match-interface-list-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_result_match_interface_list_defer_initializers \
		"$DIR/defer_generic_result_match_interface_list.meh" "$expected_stdout" \
		"$TMP/generic-result-match-interface-list-sanitizer.stderr"
}

check_defer_generic_result_match_nested_list() {
	local expected_stdout="$TMP/generic-result-match-nested-list.stdout" expected_stderr="$TMP/generic-result-match-nested-list.stderr"
	printf 'fallback\nok\ngeneric result match nested-list defer ok\n' > "$expected_stdout"
	printf 'generic result match nested-list defer stderr ok\n' > "$expected_stderr"
	check_marked_output generic_result_match_nested_list_defer_initializers "$DIR/defer_generic_result_match_nested_list.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'generic result match nested-list defer stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/generic-result-match-nested-list-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_result_match_nested_list_defer_initializers \
		"$DIR/defer_generic_result_match_nested_list.meh" "$expected_stdout" \
		"$TMP/generic-result-match-nested-list-sanitizer.stderr"
}

check_defer_generic_result_match_slice() {
	local expected_stdout="$TMP/generic-result-match-slice.stdout" expected_stderr="$TMP/generic-result-match-slice.stderr"
	printf '8\n7\ngeneric result-match slice defer ok\n' > "$expected_stdout"
	printf 'generic result-match slice defer stderr ok\n' > "$expected_stderr"
	check_marked_output generic_result_match_slice_defer_initializers "$DIR/defer_generic_result_match_slice.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'generic result-match slice defer stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/generic-result-match-slice-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_result_match_slice_defer_initializers \
		"$DIR/defer_generic_result_match_slice.meh" "$expected_stdout" \
		"$TMP/generic-result-match-slice-sanitizer.stderr"
}

check_defer_generic_result_match_string_comparison() {
	local expected_stdout="$TMP/generic-result-match-string-comparison.stdout" expected_stderr="$TMP/generic-result-match-string-comparison.stderr"
	printf 'false\ntrue\ngeneric result match string comparison defer ok\n' > "$expected_stdout"
	printf 'generic result match string comparison defer stderr ok\n' > "$expected_stderr"
	check_marked_output generic_result_match_string_comparison_defer_initializers "$DIR/defer_generic_result_match_string_comparison.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'generic result match string comparison defer stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/generic-result-match-string-comparison-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_result_match_string_comparison_defer_initializers \
		"$DIR/defer_generic_result_match_string_comparison.meh" "$expected_stdout" \
		"$TMP/generic-result-match-string-comparison-sanitizer.stderr"
}

check_defer_generic_result_match_concat() {
	local expected_stdout="$TMP/generic-result-match-concat.stdout" expected_stderr="$TMP/generic-result-match-concat.stderr"
	printf 'fallback\nok!\ngeneric result match concatenation defer ok\n' > "$expected_stdout"
	printf 'generic result match concatenation defer stderr ok\n' > "$expected_stderr"
	check_marked_output generic_result_match_concat_defer_initializers "$DIR/defer_generic_result_match_concat.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'generic result match concatenation defer stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/generic-result-match-concat-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_result_match_concat_defer_initializers \
		"$DIR/defer_generic_result_match_concat.meh" "$expected_stdout" \
		"$TMP/generic-result-match-concat-sanitizer.stderr"
}

check_defer_generic_result_match_str_bindings() {
	local expected_stdout="$TMP/generic-result-match-str-bindings.stdout" expected_stderr="$TMP/generic-result-match-str-bindings.stderr"
	printf 'failed\n10\ngeneric result match string bindings defer ok\n' > "$expected_stdout"
	printf 'generic result match string bindings defer stderr ok\n' > "$expected_stderr"
	check_marked_output generic_result_match_str_bindings_defer_initializers "$DIR/defer_generic_result_match_str_bindings.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'generic result match string bindings defer stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/generic-result-match-str-bindings-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_result_match_str_bindings_defer_initializers \
		"$DIR/defer_generic_result_match_str_bindings.meh" "$expected_stdout" \
		"$TMP/generic-result-match-str-bindings-sanitizer.stderr"
}

check_defer_explicit_interface_spread_type_arguments() {
	local expected_stdout="$TMP/defer-explicit-interface-spread.stdout" expected_stderr="$TMP/defer-explicit-interface-spread.stderr"
	printf 'defer explicit interface spread type arguments ok\n' > "$expected_stdout"
	printf 'defer explicit interface spread type arguments stderr ok\n' > "$expected_stderr"
	check_marked_output defer_explicit_interface_spread_type_arguments \
		"$DIR/defer_explicit_interface_spread_type_arguments.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'defer explicit interface spread type arguments stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/defer-explicit-interface-spread-sanitizer.stderr"
	check_defer_initializer_sanitizers defer_explicit_interface_spread_type_arguments \
		"$DIR/defer_explicit_interface_spread_type_arguments.meh" "$expected_stdout" \
		"$TMP/defer-explicit-interface-spread-sanitizer.stderr"
}

check_defer_explicit_sync_type_arguments() {
	local expected_stdout="$TMP/defer-explicit-sync.stdout" expected_stderr="$TMP/defer-explicit-sync.stderr"
	printf 'defer explicit sync type arguments ok\n' > "$expected_stdout"
	printf 'defer explicit sync type arguments stderr ok\n' > "$expected_stderr"
	check_marked_output defer_explicit_sync_type_arguments \
		"$DIR/defer_explicit_sync_type_arguments.meh" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf '%s\n' 'defer explicit sync type arguments stderr ok' 'meh leak report: 0 object(s) never freed (0 bytes total)' > "$TMP/defer-explicit-sync-sanitizer.stderr"
	check_defer_initializer_sanitizers defer_explicit_sync_type_arguments \
		"$DIR/defer_explicit_sync_type_arguments.meh" "$expected_stdout" \
		"$TMP/defer-explicit-sync-sanitizer.stderr"
}

check_defer_generic_arguments() {
	local expected_stdout="$TMP/defer-generic-recv-argument.stdout" expected_stderr="$TMP/defer-generic-recv-argument.stderr"
	printf 'defer generic receive argument ok\n' > "$expected_stdout"
	printf 'defer generic receive argument stderr ok\n' > "$expected_stderr"
	check_marked_output defer_generic_call_initializers "$DIR/defer_generic_call_initializers.meh" yes "" "" "" yes
	check_marked_output defer_generic_builtin_argument "$DIR/defer_generic_builtin_argument.meh" yes "" "" "" yes
	check_marked_output defer_generic_index_argument "$DIR/defer_generic_index_argument.meh" yes "" "" "" yes
	check_marked_output defer_generic_recv_argument "$DIR/defer_generic_recv_argument.meh" yes "" "$expected_stdout" "$expected_stderr" yes
	check_marked_output defer_generic_ownership_initializers "$DIR/defer_generic_ownership_initializers.meh" yes "" "" "" yes
}

check_defer_generic_explicit_types() {
	check_marked_output loop_explicit_generic_result "$DIR/defer_generic_loop_explicit/main.meh" yes "" "" "" yes
	check_marked_output defer_explicit_variant_type_arguments "$DIR/defer_explicit_variant_type_arguments.meh" yes "" "" "" yes
	check_marked_output defer_explicit_record_type_arguments "$DIR/defer_explicit_record_type_arguments.meh" yes "" "" "" yes
	check_marked_output loop_qualified_generic_result "$DIR/defer_generic_loop_qualified/main.meh" yes "" "" "" yes
	check_marked_output loop_generic_container_and_function_results "$DIR/defer_generic_loop_typed_parameters/main.meh" yes "" "" "" yes
}

check_defer_generic_match_initializers() {
	check_marked_output generic_match_defer_initializers "$DIR/defer_generic_match_expression.meh" yes "" "" "" yes
	check_marked_output generic_mixed_width_match_defer_initializers "$DIR/defer_generic_match_mixed_types.meh" yes "" "" "" yes
	check_marked_output generic_interface_upcast_match_defer_initializers "$DIR/defer_generic_match_interface_upcast.meh" yes "" "" "" yes
	check_defer_initializer_sanitizers generic_interface_upcast_match_defer_initializers "$DIR/defer_generic_match_interface_upcast.meh"
}

check_defer_generic_result_match_core() {
	check_marked_output generic_result_match_defer_initializers "$DIR/defer_generic_result_match_expression.meh" yes "" "" "" yes
	check_marked_output generic_explicit_result_match_defer_initializers "$DIR/defer_generic_result_match_explicit.meh" yes "" "" "" yes
	check_marked_output generic_inferred_result_match_defer_initializers "$DIR/defer_generic_result_match_inferred.meh" yes "" "" "" yes
	check_marked_output qualified_generic_spread_loop_defer "$DIR/defer_generic_spread_qualified/main.meh" yes "" "" "" yes
	check_defer_generic_nullable_result_match_loop
}

check_defer_generic_result_match_collections() {
	check_defer_generic_result_match_string_list
	check_defer_generic_result_match_interface_list
	check_defer_generic_result_match_nested_list
	check_defer_generic_result_match_slice
}

check_defer_generic_result_match_strings() {
	check_defer_generic_result_match_string_comparison
	check_defer_generic_result_match_concat
	check_defer_generic_result_match_str_bindings
}

check_defer_generic_spread_calls() {
	check_defer_explicit_interface_spread_type_arguments
	check_defer_explicit_sync_type_arguments
	printf 'generic function spread loop defer ok\n2\n1\n' > "$TMP/generic-function-spread-loop-defer.stdout"
	printf 'generic function spread loop defer stderr ok\n' > "$TMP/generic-function-spread-loop-defer.stderr"
	printf 'generic function spread loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/generic-function-spread-loop-defer-sanitizer.stderr"
	check_marked_output generic_function_spread_loop_defer "$DIR/defer_generic_spread_function_list.meh" yes "" \
		"$TMP/generic-function-spread-loop-defer.stdout" "$TMP/generic-function-spread-loop-defer.stderr" yes
	printf '21\n' > "$TMP/generic-record-spread-loop-defer.stdout"
	printf 'generic record spread defer stderr ok\n' > "$TMP/generic-record-spread-loop-defer.stderr"
	printf 'generic record spread defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/generic-record-spread-loop-defer-sanitizer.stderr"
	check_marked_output generic_record_spread_loop_defer "$DIR/defer_generic_spread_record_list.meh" yes "" \
		"$TMP/generic-record-spread-loop-defer.stdout" "$TMP/generic-record-spread-loop-defer.stderr" yes
	check_defer_initializer_sanitizers generic_record_spread_loop_defer "$DIR/defer_generic_spread_record_list.meh" \
		"$TMP/generic-record-spread-loop-defer.stdout" "$TMP/generic-record-spread-loop-defer-sanitizer.stderr"
	printf '21\n2\n' > "$TMP/generic-class-spread-loop-defer.stdout"
	printf 'generic class spread defer stderr ok\n' > "$TMP/generic-class-spread-loop-defer.stderr"
	printf 'generic class spread defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/generic-class-spread-loop-defer-sanitizer.stderr"
	check_marked_output generic_class_spread_loop_defer "$DIR/defer_generic_spread_class_list.meh" yes "" \
		"$TMP/generic-class-spread-loop-defer.stdout" "$TMP/generic-class-spread-loop-defer.stderr" yes
	check_defer_initializer_sanitizers generic_class_spread_loop_defer "$DIR/defer_generic_spread_class_list.meh" \
		"$TMP/generic-class-spread-loop-defer.stdout" "$TMP/generic-class-spread-loop-defer-sanitizer.stderr"
	printf 'selected\nselected\n' > "$TMP/generic-error-spread-loop-defer.stdout"
	printf 'generic error spread defer stderr ok\n' > "$TMP/generic-error-spread-loop-defer.stderr"
	printf 'generic error spread defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/generic-error-spread-loop-defer-sanitizer.stderr"
	check_marked_output generic_error_spread_loop_defer "$DIR/defer_generic_spread_error_list.meh" yes "" \
		"$TMP/generic-error-spread-loop-defer.stdout" "$TMP/generic-error-spread-loop-defer.stderr" yes
	check_defer_initializer_sanitizers generic_error_spread_loop_defer "$DIR/defer_generic_spread_error_list.meh" \
		"$TMP/generic-error-spread-loop-defer.stdout" "$TMP/generic-error-spread-loop-defer-sanitizer.stderr"
}

check_defer_generic_variant_spread() {
	check_generic_variant_spread
}

check_defer_generic_explicit_container_types() {
	check_marked_output defer_explicit_class_type_arguments "$DIR/defer_explicit_class_type_arguments.meh" yes "" "" "" yes
	check_marked_output defer_explicit_set_type_arguments "$DIR/defer_explicit_set_type_arguments.meh" yes "" "" "" yes
	check_marked_output defer_explicit_channel_type_arguments "$DIR/defer_explicit_channel_type_arguments.meh" yes "" "" "" yes
	printf 'B\nA\ndefer explicit buffer type arguments ok\n' > "$TMP/defer-explicit-buffer.stdout"
	printf 'defer explicit buffer type arguments stderr ok\n' > "$TMP/defer-explicit-buffer.stderr"
	printf 'defer explicit buffer type arguments stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/defer-explicit-buffer-sanitizer.stderr"
	check_marked_output defer_explicit_buffer_type_arguments "$DIR/defer_explicit_buffer_type_arguments.meh" yes "" \
		"$TMP/defer-explicit-buffer.stdout" "$TMP/defer-explicit-buffer.stderr" yes
	check_defer_initializer_sanitizers defer_explicit_buffer_type_arguments "$DIR/defer_explicit_buffer_type_arguments.meh" \
		"$TMP/defer-explicit-buffer.stdout" "$TMP/defer-explicit-buffer-sanitizer.stderr"
	check_marked_output defer_explicit_function_type_arguments "$DIR/defer_explicit_function_type_arguments.meh" yes "" "" "" yes
}

check_defer_generic_match_sanitizers() {
	check_defer_initializer_sanitizers generic_match_defer_initializers "$DIR/defer_generic_match_expression.meh"
}

check_defer_generic_result_match_sanitizers() {
	check_defer_initializer_sanitizers generic_result_match_defer_initializers "$DIR/defer_generic_result_match_expression.meh"
	check_defer_initializer_sanitizers generic_explicit_result_match_defer_initializers "$DIR/defer_generic_result_match_explicit.meh"
	check_defer_initializer_sanitizers generic_inferred_result_match_defer_initializers "$DIR/defer_generic_result_match_inferred.meh"
	check_marked_output generic_qualified_result_match_defer_initializers "$DIR/defer_generic_result_match_qualified/main.meh" yes "" "" "" yes
	check_defer_initializer_sanitizers generic_qualified_result_match_defer_initializers "$DIR/defer_generic_result_match_qualified/main.meh"
}

check_defer_generic_explicit_type_sanitizers() {
	check_defer_initializer_sanitizers defer_explicit_record_type_arguments "$DIR/defer_explicit_record_type_arguments.meh"
	check_defer_initializer_sanitizers defer_explicit_class_type_arguments "$DIR/defer_explicit_class_type_arguments.meh"
	check_defer_initializer_sanitizers defer_explicit_set_type_arguments "$DIR/defer_explicit_set_type_arguments.meh"
	check_defer_initializer_sanitizers defer_explicit_channel_type_arguments "$DIR/defer_explicit_channel_type_arguments.meh"
	check_defer_initializer_sanitizers defer_explicit_function_type_arguments "$DIR/defer_explicit_function_type_arguments.meh"
}

check_defer_generic_spread_sanitizer() {
	printf 'generic function spread loop defer ok\n2\n1\n' > "$TMP/generic-function-spread-loop-defer.stdout"
	printf 'generic function spread loop defer stderr ok\n' > "$TMP/generic-function-spread-loop-defer.stderr"
	printf 'generic function spread loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/generic-function-spread-loop-defer-sanitizer.stderr"
	check_defer_initializer_sanitizers generic_function_spread_loop_defer "$DIR/defer_generic_spread_function_list.meh" \
		"$TMP/generic-function-spread-loop-defer.stdout" "$TMP/generic-function-spread-loop-defer-sanitizer.stderr"
}

check_defer_generic_initializer_tail() {
	check_marked_output loop_generic_move_argument "$DIR/defer_generic_move_argument/main.meh" yes "" "" "" yes
	check_defer_explicit_list_type_arguments
	check_defer_generic_list_literals
	check_defer_generic_initializer_diagnostics
	check_defer_generic_receive_diagnostics
	check_defer_generic_self_receiver_object
	check_defer_generic_function_value_receiver
	printf 'generic initializer defer check: inferred, explicit and module calls preserve scalar results, argument counts and every callback\n'
}

check_defer_generic_nullable_result_match_loop() {
	local backend rc timeout fixture="$DIR/defer_generic_nullable_result_match_loop.meh"
	local work="$TMP/defer-generic-nullable-result-match"
	local expected_stdout="$work/expected.stdout" expected_stderr="$work/expected.stderr"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: nullable result-match defer checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf '7\nnullable generic result-match loop defer ok\n' > "$expected_stdout"
	printf 'nullable generic result-match loop defer stderr ok\n' > "$expected_stderr"
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-check-cache" \
			"$timeout" -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
			> "$work/$backend-check.log" 2>&1 || { cat "$work/$backend-check.log" >&2; return 1; }
	done
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/direct-object-cache" \
		"$timeout" -k 5 90 "$MEHC" build "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force \
		-o "$work/direct.o" > "$work/direct-object.log" 2>&1 || { cat "$work/direct-object.log" >&2; return 1; }
	MEH_BACKEND=llvm MEH_CACHE_DIR="$work/llvm-ir-cache" \
		"$timeout" -k 5 90 "$MEHC" emit-ir "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force \
		-o "$work/llvm.ll" > "$work/llvm-ir.log" 2>&1 || { cat "$work/llvm-ir.log" >&2; return 1; }
	for backend in darwin-arm64 llvm; do
		if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-runtime-cache" \
			"$timeout" -k 10 120 "$MEHC" build "$fixture" --force --runtime full \
			--stdlib "$MEH_COMPILER_ROOT/stdlib" --static-runtime --static-stdlib -o "$work/$backend" \
			> "$work/$backend-runtime-build.log" 2>&1; then
			if grep -Fq 'SecBridge.h' "$work/$backend-runtime-build.log"; then
				printf 'nullable result-match loop defer: paired checks and objects passed; runtime comparison skipped because SecBridge.h is unavailable\n'
				return 0
			fi
			cat "$work/$backend-runtime-build.log" >&2
			return 1
		fi
		"$timeout" -k 5 15 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr" || {
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; return 1;
		}
		cmp "$expected_stdout" "$work/$backend.stdout" || return 1
		cmp "$expected_stderr" "$work/$backend.stderr" || return 1
	done
	cmp "$work/darwin-arm64.stdout" "$work/llvm.stdout" || return 1
	cmp "$work/darwin-arm64.stderr" "$work/llvm.stderr" || return 1
	printf '%s\n' 'nullable generic result-match loop defer stderr ok' \
		'meh leak report: 0 object(s) never freed (0 bytes total)' > "$work/sanitizer.stderr"
	check_defer_initializer_sanitizers generic_nullable_result_match_loop "$fixture" \
		"$expected_stdout" "$work/sanitizer.stderr"
	printf 'nullable result-match loop defer: both backends match exact output and exit status\n'
}

check_generic_variant_spread() {
	local work="$TMP/generic-variant-spread-codegen" timeout backend sanitizer executable rc stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: generic variant spread checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	check_marked_output generic_variant_spread_loop_defer "$DIR/defer_generic_spread_variant_list.meh" yes "" "" "" yes
	printf 'generic variant spread loop defer ok\n' > "$work/expected.stdout"
	printf 'generic variant spread loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$DIR/defer_generic_spread_variant_list.meh" --force \
				--runtime full --stdlib "$stdlib" --static-runtime --static-stdlib \
				"--sanitize=$sanitizer" -o "$executable" > "$work/$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s generic variant spread %s output or status differs\n' "$backend" "$sanitizer" >&2
				diff -u "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" >&2 || true
				diff -u "$work/expected.stderr" "$work/$backend-$sanitizer.stderr" >&2 || true
				return 1
			fi
		done
		printf 'generic variant spread loop defer %s sanitizer passed on both backends\n' "$sanitizer"
	done
	printf 'generic variant spread loop defer passed paired full-runtime leak and sanitizer checks\n'
}

check_defer_initializer_sanitizers() {
	local label="$1" fixture="$2" marker="${1//_/ }" work="$TMP/$1-sanitizers" timeout backend sanitizer executable rc stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	local expected_stdout="${3:-}" expected_stderr="${4:-}"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: generic defer initializer checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	if [[ -z "$expected_stdout" ]]; then
		printf '%s ok\n' "$marker" > "$work/expected.stdout"
		expected_stdout="$work/expected.stdout"
	fi
	if [[ -z "$expected_stderr" ]]; then
		printf '%s stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' "$marker" > "$work/expected.stderr"
		expected_stderr="$work/expected.stderr"
	fi
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 10 120 "$MEHC" build "$fixture" --force --runtime full \
				--stdlib "$stdlib" --static-runtime --static-stdlib "--sanitize=$sanitizer" -o "$executable" \
				> "$work/$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 10 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$expected_stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$expected_stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s %s defer %s output, status or leak report differs\n' "$backend" "$label" "$sanitizer" >&2
				diff -u "$expected_stdout" "$work/$backend-$sanitizer.stdout" >&2 || true
				diff -u "$expected_stderr" "$work/$backend-$sanitizer.stderr" >&2 || true
				return 1
			fi
		done
		printf '%s defer %s sanitizer passed on both backends\n' "$label" "$sanitizer"
	done
}

check_defer_generic_receive_diagnostics() {
	local work="$TMP/defer-generic-receive-diagnostics" backend mode rc fixture="$DIR/defer_generic_recv_nonchannel_negative.meh"
	local stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	local -a args
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		for mode in check build; do
			args=("$fixture" --stdlib "$stdlib")
			if [[ "$mode" == build ]]; then args+=(--force --static-runtime --static-stdlib -o "$work/$backend"); fi
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
				gtimeout -k 5 90 "$MEHC" "$mode" "${args[@]}" > "$work/$backend-$mode.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$fixture:9:1: error: channel receive requires a channel, got int64" "$work/$backend-$mode.log" && \
				[[ "$(grep -Fc 'error:' "$work/$backend-$mode.log")" == 1 ]] && [[ ! -e "$work/$backend" ]] || {
				cat "$work/$backend-$mode.log" >&2; return 1;
			}
		done
	done
	printf 'generic receive diagnostics: invalid channels retain one source-labelled error in check and build\n'
}

check_defer_generic_self_receiver_object() {
	local work="$TMP/defer-generic-self-receiver" fixture="$DIR/defer_generic_self_receiver.meh"
	local stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" backend
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-check-cache" \
			gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$stdlib" > "$work/$backend-check.log" 2>&1; then
			cat "$work/$backend-check.log" >&2; return 1
		fi
	done
	if ! driver_env MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/direct-cache" \
		gtimeout -k 5 90 "$MEHC" build "$fixture" -o "$work/direct.o" --force > "$work/direct-build.log" 2>&1; then
		cat "$work/direct-build.log" >&2; return 1
	fi
	[[ -s "$work/direct.o" ]] || { printf 'error: direct generic self-receiver object is missing\n' >&2; return 1; }
	if ! driver_env MEH_BACKEND=llvm MEH_CACHE_DIR="$work/llvm-cache" \
		gtimeout -k 5 60 "$MEHC" emit-ir "$fixture" -o "$work/main.ll" --force > "$work/llvm-ir.log" 2>&1; then
		cat "$work/llvm-ir.log" >&2; return 1
	fi
	if ! "$OPT" '--passes=globaldce,default<O2>' "$work/main.ll" -o "$work/main.bc" > "$work/llvm-opt.log" 2>&1 ||
		! "$LLC" -filetype=obj -O2 -relocation-model=pic "--mtriple=$TRIPLE" "$work/main.bc" -o "$work/llvm.o" > "$work/llvm-object.log" 2>&1; then
		cat "$work/llvm-opt.log" "$work/llvm-object.log" >&2; return 1
	fi
	[[ -s "$work/llvm.o" ]] || { printf 'error: LLVM generic self-receiver object is missing\n' >&2; return 1; }
	printf 'generic self-receiver defer check: both analyzers accept and direct/LLVM Mach-O objects generate; the driver avoids a fresh runtime link that may require host SecBridge.h\n'
}

check_scalar_tuple_abi() {
	local work="$TMP/scalar-tuple-abi" fixture="$DIR/scalar_tuple_abi.meh" status
	local stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" runtime="$MEH_COMPILER_ROOT/mehc/libmeh_runtime.dylib"
	local timeout backend
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar tuple checks require timeout or gtimeout\n' >&2; return 1; }
	[[ -f "$runtime" ]] || { printf 'error: scalar tuple LLVM execution requires the built runtime library: %s\n' "$runtime" >&2; return 1; }
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-check-cache" \
			"$timeout" -k 5 60 "$MEHC" check "$fixture" --stdlib "$stdlib" > "$work/$backend-check.log" 2>&1; then
			cat "$work/$backend-check.log" >&2; return 1
		fi
	done
	if ! driver_env MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/direct-cache" \
		"$timeout" -k 5 90 "$MEHC" build "$fixture" --stdlib "$stdlib" --force -o "$work/direct.o" \
		> "$work/direct-build.log" 2>&1; then
		cat "$work/direct-build.log" >&2; return 1
	fi
	if ! driver_env MEH_BACKEND=llvm MEH_CACHE_DIR="$work/llvm-cache" \
		"$timeout" -k 5 90 "$MEHC" emit-ir "$fixture" --stdlib "$stdlib" --strip never --force -o "$work/main.ll" \
		> "$work/llvm-ir.log" 2>&1; then
		cat "$work/llvm-ir.log" >&2; return 1
	fi
	if ! "$OPT" --passes='internalize,globaldce,default<O2>' --internalize-public-api-list=mehfn.tupletest.Verify \
		"$work/main.ll" -o "$work/main.bc" > "$work/llvm-opt.log" 2>&1 ||
		! "$LLC" -filetype=obj -O2 -relocation-model=pic "--mtriple=$TRIPLE" "$work/main.bc" -o "$work/llvm.o" \
		> "$work/llvm-object.log" 2>&1; then
		cat "$work/llvm-opt.log" "$work/llvm-object.log" >&2; return 1
	fi
	cat > "$work/direct-harness.c" <<'EOF'
#include <stdint.h>
extern int64_t verify_tuple(void) __asm__("_direct.Verify");
int main(void) { return (int)verify_tuple(); }
EOF
	cat > "$work/llvm-harness.c" <<'EOF'
#include <stdint.h>
extern int64_t verify_tuple(void) __asm__("_mehfn.tupletest.Verify");
int main(void) { return (int)verify_tuple(); }
EOF
	if ! "$CLANG" "$work/direct-harness.c" "$work/direct.o" "$runtime" "-Wl,-rpath,$MEH_COMPILER_ROOT/mehc" \
			-o "$work/direct" > "$work/direct-link.log" 2>&1 ||
		! "$CLANG" "$work/llvm-harness.c" "$work/llvm.o" "$runtime" "-Wl,-rpath,$MEH_COMPILER_ROOT/mehc" \
			-o "$work/llvm" > "$work/llvm-link.log" 2>&1; then
		cat "$work/direct-link.log" "$work/llvm-link.log" >&2; return 1
	fi
	: > "$work/expected.stdout"
	: > "$work/expected.stderr"
	for backend in direct llvm; do
		set +e
		"$timeout" -k 5 10 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		status=$?
		set -e
		[[ "$status" == 0 ]] && cmp -s "$work/expected.stdout" "$work/$backend.stdout" && \
			cmp -s "$work/expected.stderr" "$work/$backend.stderr" || {
			printf 'error: %s scalar tuple execution returned %s or emitted output\n' "$backend" "$status" >&2
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; return 1
		}
	done
	printf 'scalar tuple ABI: generic pairs, destructuring, loop calls and register-to-stack arguments passed on both backends\n'
}

check_wide_scalar_tuples() {
	MEHC="$MEHC" bash "$DIR/check_wide_scalar_tuples.sh"
	check_verbose_direct "$DIR/wide_scalar_tuples.meh" 1 wide-scalar-tuples 60
}

check_managed_tuple_ownership_builtins() {
	MEHC="$MEHC" bash "$DIR/check_managed_tuple_ownership.sh"
}

check_managed_tuple_multi_results() {
	MEHC="$MEHC" bash "$DIR/check_managed_tuple_multi_results.sh"
}

check_record_tuples() {
	MEHC="$MEHC" bash "$DIR/check_record_tuples.sh"
}

check_manual_managed_tuple_results() {
	MEHC="$MEHC" bash "$DIR/check_manual_managed_tuple_results.sh"
}

check_borrowed_managed_tuple_results() {
	MEHC="$MEHC" bash "$DIR/check_borrowed_managed_tuple_results.sh"
}

check_managed_tuple_lifetimes() {
	local work="$TMP/managed-tuple-lifetimes" fixture="$DIR/managed_tuple_lifetimes.meh"
	local stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" timeout backend sanitizer rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: managed tuple checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'managed tuple lifetimes ok\n' > "$work/expected.stdout"
	printf 'managed tuple lifetimes stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for sanitizer in none address undefined thread; do
		local -a flags=(--stdlib "$stdlib" --force --runtime full --static-runtime --static-stdlib)
		if [[ "$sanitizer" != none ]]; then flags+=("--sanitize=$sanitizer"); fi
		for backend in darwin-arm64 llvm; do
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 90 "$MEHC" build "$fixture" "${flags[@]}" -o "$work/$backend-$sanitizer" \
				> "$work/$backend-$sanitizer.log" 2>&1; then
				cat "$work/$backend-$sanitizer.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 "$timeout" -k 5 10 "$work/$backend-$sanitizer" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s managed tuple lifetimes (%s) returned %s or emitted unexpected output\n' "$backend" "$sanitizer" "$rc" >&2
				cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
	done
	printf 'managed tuple lifetimes: aliases, copies, replacement, discards and cleanup pass normal/ASan/UBSan/TSan on both backends\n'
	check_managed_tuple_ownership_diagnostics
}

check_managed_tuple_ownership_diagnostics() {
	local work="$TMP/managed-tuple-ownership" fixture rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: managed tuple diagnostics require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf '%s\n' '@manual' 'fn identity[T](value:T) T { ret value }' \
		'fn main() { pair = identity(("value-" + int64(1).str(), int64(7))); first, second = pair; println(first); println(second.str()) }' \
		> "$work/manual.meh"
	fixture="$work/manual.meh"
	if ! driver_env MEH_BACKEND=llvm "$timeout" -k 5 30 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
		> "$work/manual-check.log" 2>&1; then
		cat "$work/manual-check.log" >&2; return 1
	fi
	set +e
	driver_env MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/manual-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$work/manual.o" \
		> "$work/manual-build.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" != 1 || -e "$work/manual.o" ]] || \
		! grep -Fq 'does not support returning borrowed managed tuple parameters' "$work/manual-build.log" || \
		! grep -Fq "$fixture:" "$work/manual-build.log"; then
		cat "$work/manual-build.log" >&2; return 1
	fi
	printf 'managed tuple ownership: source-labelled rejection remains for manual borrowed returns without a matching borrow contract\n'
}

check_defer_generic_function_value_receiver() {
	local label=defer_generic_loop_function_value_receiver
	local fixture="$DIR/$label.meh"
	local expected="$TMP/$label-expected"
	local interfaceLabel=generic_function_value_interface_receiver_defer
	local interfaceFixture="$DIR/defer_generic_function_value_interface_receiver.meh"
	local interfaceExpected="$TMP/$interfaceLabel-expected"
	mkdir -p "$expected"
	mkdir -p "$interfaceExpected"
	printf '11\n10\ndefer generic loop function value receiver ok\n' > "$expected/stdout"
	printf 'defer generic loop function value receiver stderr ok\n' > "$expected/stderr"
	printf 'defer generic loop function value receiver stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$expected/sanitizer.stderr"
	check_marked_output "$label" "$fixture" yes source-runtime "$expected/stdout" "$expected/stderr" yes
	check_defer_initializer_sanitizers "$label" "$fixture" "$expected/stdout" "$expected/sanitizer.stderr"
	printf 'generic function-value interface receiver defer ok\n' > "$interfaceExpected/stdout"
	printf 'generic function-value interface receiver defer stderr ok\n' > "$interfaceExpected/stderr"
	printf 'generic function-value interface receiver defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$interfaceExpected/sanitizer.stderr"
	check_marked_output "$interfaceLabel" "$interfaceFixture" yes "" \
		"$interfaceExpected/stdout" "$interfaceExpected/stderr" yes
	check_defer_initializer_sanitizers "$interfaceLabel" "$interfaceFixture" \
		"$interfaceExpected/stdout" "$interfaceExpected/sanitizer.stderr"
	local stringLabel=defer_generic_loop_function_value_string_result
	local stringFixture="$DIR/$stringLabel.meh"
	local stringExpected="$TMP/$stringLabel-expected"
	mkdir -p "$stringExpected"
	printf 'defer generic loop function value string result ok\n' > "$stringExpected/stdout"
	printf 'defer generic loop function value string result stderr ok\n' > "$stringExpected/stderr"
	printf 'defer generic loop function value string result stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$stringExpected/sanitizer.stderr"
	check_marked_output "$stringLabel" "$stringFixture" yes source-runtime "$stringExpected/stdout" "$stringExpected/stderr" yes
	check_defer_initializer_sanitizers "$stringLabel" "$stringFixture" "$stringExpected/stdout" "$stringExpected/sanitizer.stderr"
}

check_defer_explicit_list_type_arguments() {
	check_marked_output defer_explicit_list_type_arguments "$DIR/defer_explicit_list_type_arguments.meh" yes "" "" "" yes
	check_marked_output defer_explicit_map_type_arguments "$DIR/defer_explicit_map_type_arguments.meh" yes "" "" "" yes
	check_defer_generic_source_diagnostic defer-explicit-list-types "$DIR/defer_generic_list_type_argument_negative/main.meh" \
		"argument 1 to function 'Length\$list:int64' requires list:int64, got string"
}

check_defer_generic_list_literals() {
	check_marked_output defer_generic_list_literals "$DIR/defer_generic_list_literals.meh" yes "" "" "" yes
	check_defer_generic_source_diagnostic defer-generic-list-mixed "$DIR/defer_generic_list_literal_mixed_negative/main.meh" \
		'list literal element 2 is string, expected int64'
	check_defer_generic_source_diagnostic defer-generic-list-empty "$DIR/defer_generic_list_literal_empty_negative/main.meh" \
		'cannot infer a list element type from an empty literal; declare the type (e.g. []int)'
	check_defer_generic_list_literal_aggregate_fallback
}

check_defer_generic_list_literal_aggregate_fallback() {
	local work="$TMP/defer-generic-list-aggregate"
	local fixture="$DIR/defer_generic_list_literal_aggregate_fallback/main.meh"
	local expected_stdout="$work/expected.stdout" expected_stderr="$work/expected.stderr"
	mkdir -p "$work"
	printf '2\n1\n' > "$expected_stdout"
	: > "$expected_stderr"
	check_marked_output defer_generic_list_literal_aggregate_fallback "$fixture" yes "" \
		"$expected_stdout" "$expected_stderr" yes
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/sanitizer.stderr"
	check_defer_initializer_sanitizers defer_generic_list_literal_aggregate_fallback "$fixture" \
		"$expected_stdout" "$work/sanitizer.stderr"
}

check_defer_generic_source_diagnostic() {
	local work="$TMP/$1" fixture="$2" expected="$3" backend mode rc
	local stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	local -a args
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		for mode in check build; do
			args=("$fixture" --stdlib "$stdlib")
			if [[ "$mode" == build ]]; then args+=(--force --static-runtime --static-stdlib -o "$work/$backend"); fi
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
				gtimeout -k 5 90 "$MEHC" "$mode" "${args[@]}" > "$work/$backend-$mode.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$backend-$mode.log" && \
				grep -Fq "$fixture:5:1: error:" "$work/$backend-$mode.log" && \
				[[ "$(grep -Fc 'error:' "$work/$backend-$mode.log")" == 1 ]] && [[ ! -e "$work/$backend" ]] || {
				cat "$work/$backend-$mode.log" >&2; return 1;
			}
		done
	done
}

check_defer_generic_initializer_diagnostics() {
	local work="$TMP/defer-generic-initializers" label backend fixture expected rc
	mkdir -p "$work"
	for label in wrong_argument_fixed wrong_arity conflict constraint inaccessible builtin_shadow; do
		fixture="$DIR/defer_generic_$label/main.meh"
		case "$label" in
			wrong_argument_fixed) expected="argument 2 to function 'provider.WithCode\$int64' requires int64, got string" ;;
			wrong_arity) expected="wrong number of arguments to 'provider.Identity'" ;;
			conflict) expected="cannot infer the type parameter for argument 2 of 'provider.Pair'" ;;
			constraint) expected="type argument 'string' for 'T' of 'provider.IntegerOnly' does not satisfy 'integer'" ;;
			inaccessible) expected="cannot call 'hidden' from module 'main': lowercase functions are private to their module" ;;
			builtin_shadow) expected='len() requires a list, map, set or string, got int64' ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Fq "$fixture:5" "$work/$label-$backend.log" && \
				[[ "$(grep -Fc 'error:' "$work/$label-$backend.log")" == 1 ]] || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	printf 'generic initializer diagnostics: argument, binding, constraint, visibility and builtin errors retain source labels\n'
}

check_borrowed_result_source_indices() {
	check_marked_output borrowed_result_source_indices "$DIR/borrowed_result_source_indices/main.meh" yes "" "" "" yes
	check_borrowed_result_source_diagnostics
}

check_borrowed_result_source_diagnostics() {
	local work="$TMP/borrowed-result-sources" label backend mode fixture expected line rc
	mkdir -p "$work"
	for label in direct_borrow_second_negative module_borrow_second_negative direct_live_borrow live_borrow; do
		fixture="$DIR/borrowed_source_$label/main.meh"
		line=8
		expected="cannot consume 'second' while it is borrowed"
		case "$label" in
			direct_borrow_second_negative) line=10 ;;
			direct_live_borrow) expected="cannot consume 'owner' while it is borrowed"; line=9 ;;
			live_borrow) expected="cannot consume 'owner' while it is borrowed"; line=7 ;;
		esac
		for backend in darwin-arm64 llvm; do
			for mode in check build; do
				local args=("$mode" "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib")
				if [[ "$mode" == build ]]; then args+=(--force -o "$work/$label-$backend"); fi
				set +e
				driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-cache" \
					gtimeout -k 5 60 "$MEHC" "${args[@]}" > "$work/$label-$backend-$mode.log" 2>&1
				rc=$?
				set -e
				[[ "$rc" == 1 && ! -e "$work/$label-$backend" ]] && \
					grep -Fq "$expected" "$work/$label-$backend-$mode.log" && \
					grep -Fq "$fixture:$line" "$work/$label-$backend-$mode.log" && \
					[[ "$(grep -Fc 'error:' "$work/$label-$backend-$mode.log")" == 1 ]] || { cat "$work/$label-$backend-$mode.log" >&2; return 1; }
			done
		done
	done
	printf 'borrowed result sources: direct and module aliases protect their declared owners\n'
}

check_module_qualified_take() {
	check_marked_output module_qualified_implicit_take "$DIR/module_qualified_implicit_take/main.meh" yes "" "" "" yes
	check_module_qualified_take_diagnostics
}

check_module_qualified_take_diagnostics() {
	local work="$TMP/module-qualified-take" label backend mode fixture expected line rc
	mkdir -p "$work"
	for label in module_string_read module_class_read borrowed_parameter bad_arity captured_read; do
		fixture="$DIR/module_take_$label/main.meh"
		line=7
		expected="use of moved value 'value'"
		case "$label" in
			borrowed_parameter) expected="cannot transfer borrowed value 'value'"; line=5 ;;
			bad_arity) expected="function 'provider.Consume' expects 1 arguments, got 2"; line=6 ;;
			captured_read) line=10 ;;
		esac
		for backend in darwin-arm64 llvm; do
			for mode in check build; do
				local args=("$mode" "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib")
				if [[ "$mode" == build ]]; then args+=(--force -o "$work/$label-$backend"); fi
				set +e
				driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-cache" \
					gtimeout -k 5 60 "$MEHC" "${args[@]}" > "$work/$label-$backend-$mode.log" 2>&1
				rc=$?
				set -e
				[[ "$rc" == 1 && ! -e "$work/$label-$backend" ]] && \
					grep -Fq "$expected" "$work/$label-$backend-$mode.log" && \
					grep -Fq "$fixture:$line" "$work/$label-$backend-$mode.log" && \
					[[ "$(grep -Fc 'error:' "$work/$label-$backend-$mode.log")" == 1 ]] || { cat "$work/$label-$backend-$mode.log" >&2; return 1; }
			done
		done
	done
	printf 'module take diagnostics: named and captured values move, borrowed parameters stay protected and invalid arity preserves state\n'
}

check_generic_argument_validation() {
	local work="$TMP/generic-argument-validation"
	mkdir -p "$work"
	printf 'defer generic runtime scalar/managed ok\n' > "$work/expected.stdout"
	printf 'defer generic runtime scalar/managed stderr ok\n' > "$work/expected.stderr"
	check_marked_output generic_argument_runtime "$DIR/generic_argument_runtime/main.meh" yes "" "$work/expected.stdout" "$work/expected.stderr" yes
	check_marked_output direct_generic_argument_analysed_once "$DIR/generic_argument_loop_direct_analyse_once/main.meh" yes "" "" "" yes
	check_marked_output loop_explicit_generic_taking_result "$DIR/generic_argument_loop_explicit_taking_simple/main.meh" yes "" "" "" yes
	printf 'inferred ownership generic arguments ok\n' > "$work/inferred-ownership.stdout"
	printf 'inferred ownership generic arguments stderr ok\n' > "$work/inferred-ownership.stderr"
	check_marked_output inferred_ownership_generic_arguments "$DIR/generic_argument_inferred_ownership/main.meh" yes "" "$work/inferred-ownership.stdout" "$work/inferred-ownership.stderr" yes
	check_marked_output inferred_shared_sync_generic_arguments "$DIR/generic_argument_inferred_shared_sync/main.meh" yes "" "" "" yes
	check_marked_output module_generic_argument_analysed_once "$DIR/generic_argument_loop_module_analyse_once/main.meh" yes "" "" "" yes
	check_marked_output manual_generic_alias_ownership "$DIR/manual_generic_alias_ownership.meh" yes "" "" "" yes
	check_marked_output generic_symbol_encoding "$DIR/generic_symbol_encoding/main.meh" yes "" "" "" yes
	check_generic_argument_diagnostics
}

check_generic_argument_diagnostics() {
	local work="$TMP/generic-argument-validation" label backend mode fixture expected line rc
	mkdir -p "$work"
	for label in wrong_explicit_identity wrong_explicit_typeargs_count wrong_unknown_type wrong_explicit_constraint wrong_inferred_fixed wrong_call_arity wrong_conflict_current wrong_ownership_conflict multiline manual_explicit_owner manual_module_owner; do
		fixture="$DIR/generic_argument_$label/main.meh"
		line=3
		case "$label" in
			wrong_explicit_identity) expected="argument 1 to function 'Identity\$int64' requires int64, got string"; line=5 ;;
			wrong_explicit_typeargs_count) expected="wrong number of type arguments to 'Identity'; expected 1" ;;
			wrong_unknown_type) expected="unknown type argument 'MissingGenericType' to 'Identity'" ;;
			wrong_explicit_constraint) expected="type argument 'string' for 'T' of 'IntegerOnly' does not satisfy 'integer'" ;;
			wrong_inferred_fixed) expected="argument 2 to function 'WithCode\$int64' requires int64, got string" ;;
			wrong_call_arity) expected="wrong number of arguments to 'Identity'" ;;
			wrong_conflict_current) expected="cannot infer the type parameter for argument 2 of 'Pair'" ;;
			wrong_ownership_conflict) expected="cannot infer the type parameter for argument 2 of 'Pair'"; line=5 ;;
			multiline) expected="argument 1 to function 'Fixed\$int64' requires int64, got string"; line=5 ;;
			manual_explicit_owner|manual_module_owner) expected="owned value 'owner' is not destroyed in manual function"; line=6 ;;
		esac
		for backend in darwin-arm64 llvm; do
			for mode in check build; do
				local args=("$mode" "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib")
				if [[ "$mode" == build ]]; then args+=(--force -o "$work/$label-$backend"); fi
				set +e
				driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-cache" \
					gtimeout -k 5 60 "$MEHC" "${args[@]}" > "$work/$label-$backend-$mode.log" 2>&1
				rc=$?
				set -e
				[[ "$rc" == 1 && ! -e "$work/$label-$backend" ]] && \
					grep -Fq "$expected" "$work/$label-$backend-$mode.log" && \
					grep -Fq "$fixture:$line" "$work/$label-$backend-$mode.log" && \
					[[ "$(grep -Fc 'error:' "$work/$label-$backend-$mode.log")" == 1 ]] || { cat "$work/$label-$backend-$mode.log" >&2; return 1; }
			done
		done
	done
	printf 'generic argument diagnostics: explicit and inferred specialisations retain compatibility, arity, constraint and source checks in check/build\n'
}

check_defer_literal_width_cells() {
	check_marked_output defer_literal_width_cells "$DIR/defer_literal_width_cells.meh" yes "" "" "" yes
}

check_deferred_cell_frees() {
	check_marked_output free_callback_cells "$DIR/free_callback_cells.meh" yes "" "" "" yes
}

check_manual_deferred_frees() {
	check_marked_output root_defer_free_call "$DIR/manual_deferred_free_root_call.meh" yes "" "" "" yes
	check_marked_output root_defer_free_block "$DIR/manual_deferred_free_root_block.meh" yes "" "" "" yes
	check_marked_output manual_deferred_shared_alias "$DIR/manual_deferred_shared_alias_control.meh" yes "" "" "" yes
	check_marked_output manual_deferred_unrelated_lambda "$DIR/manual_deferred_unrelated_lambda.meh" yes "" "" "" yes
	check_marked_output manual_deferred_multi-free_block "$DIR/manual_deferred_multi_free_block.meh" yes "" "" "" yes
	check_marked_output manual_deferred_free_group "$DIR/manual_deferred_free_group.meh" yes "" "" "" yes
	check_marked_output manual_deferred_root_body_groups "$DIR/manual_deferred_root_body.meh" yes "" "" "" yes
	check_marked_output manual_linear_deferred_take_calls "$DIR/manual_deferred_take_calls.meh" yes "" "" "" yes
	printf 'merged manual defer transfers ok\n' > "$TMP/manual-deferred-merged-conditional.stdout"
	printf 'merged manual defer transfers stderr ok\n' > "$TMP/manual-deferred-merged-conditional.stderr"
	printf 'merged manual defer transfers stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/manual-deferred-merged-conditional-sanitizer.stderr"
	check_marked_output manual_deferred_merged_conditional_transfer "$DIR/manual_deferred_merged_conditional_transfer.meh" yes "" \
		"$TMP/manual-deferred-merged-conditional.stdout" "$TMP/manual-deferred-merged-conditional.stderr" yes
	check_defer_initializer_sanitizers manual_deferred_merged_conditional_transfer "$DIR/manual_deferred_merged_conditional_transfer.meh" \
		"$TMP/manual-deferred-merged-conditional.stdout" "$TMP/manual-deferred-merged-conditional-sanitizer.stderr"
	printf 'independent manual defer conditions ok\n' > "$TMP/manual-deferred-independent-conditions.stdout"
	printf 'independent manual defer conditions stderr ok\n' > "$TMP/manual-deferred-independent-conditions.stderr"
	printf 'independent manual defer conditions stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/manual-deferred-independent-conditions-sanitizer.stderr"
	check_marked_output manual_deferred_independent_conditionals "$DIR/manual_deferred_independent_conditionals.meh" yes "" \
		"$TMP/manual-deferred-independent-conditions.stdout" "$TMP/manual-deferred-independent-conditions.stderr" yes
	check_defer_initializer_sanitizers manual_deferred_independent_conditionals "$DIR/manual_deferred_independent_conditionals.meh" \
		"$TMP/manual-deferred-independent-conditions.stdout" "$TMP/manual-deferred-independent-conditions-sanitizer.stderr"
	printf 'manual deferred member assignment transfer ok\n' > "$TMP/manual-deferred-member-assignment.stdout"
	printf 'manual deferred member assignment transfer stderr ok\n' > "$TMP/manual-deferred-member-assignment.stderr"
	printf 'manual deferred member assignment transfer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/manual-deferred-member-assignment-sanitizer.stderr"
	check_marked_output manual_deferred_member_assignment_transfer "$DIR/manual_deferred_member_assignment_transfer.meh" yes "" \
		"$TMP/manual-deferred-member-assignment.stdout" "$TMP/manual-deferred-member-assignment.stderr" yes
	check_defer_initializer_sanitizers manual_deferred_member_assignment_transfer "$DIR/manual_deferred_member_assignment_transfer.meh" \
		"$TMP/manual-deferred-member-assignment.stdout" "$TMP/manual-deferred-member-assignment-sanitizer.stderr"
	check_manual_deferred_predicate_mutation
}
