check_cross_file_calls() {
	local fixture="$DIR/cross_file/main.meh" backend backend_lower executable rc
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/cross-file-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/cross-file-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/cross-file-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/cross-file-$backend.stdout" 2> "$TMP/cross-file-$backend.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/cross-file-$backend.status"
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/cross-file-direct.$suffix" "$TMP/cross-file-LLVM.$suffix" || {
			printf 'error: direct and LLVM differ for the cross-file stack-argument fixture (%s)\n' "$suffix" >&2; return 1;
		}
	done
	[[ "$(cat "$TMP/cross-file-direct.status")" == 0 ]] || {
		printf 'error: cross-file fixture returned a failure status\n' >&2; return 1;
	}
	printf 'cross-file check: direct and LLVM match sibling-module calls with a stack-passed argument; unreachable unsupported function is ignored\n'
}

check_cross_module_calls() {
	local fixture="$DIR/cross_module/main.meh" backend backend_lower executable rc
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/cross-module-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/cross-module-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/cross-module-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/cross-module-$backend.stdout" 2> "$TMP/cross-module-$backend.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/cross-module-$backend.status"
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/cross-module-direct.$suffix" "$TMP/cross-module-LLVM.$suffix" || {
			printf 'error: direct and LLVM differ for the imported-source stack-argument fixture (%s)\n' "$suffix" >&2; return 1;
		}
	done
	[[ "$(cat "$TMP/cross-module-direct.status")" == 0 ]] || {
		printf 'error: imported-source fixture returned a failure status\n' >&2; return 1;
	}
	printf 'cross-module check: direct and LLVM match imported exported and internal helper calls, stack arguments and unreachable unsupported code\n'
}

check_imported_enums() {
	local fixture="$DIR/imported_enums/main.meh" backend executable rc work="$TMP/imported-enums" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: imported enum checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work/reject/codes"
	printf 'imported enums ok\n' > "$work/expected.stdout"
	printf 'imported enums stderr ok\n' > "$work/expected.stderr"
	cp "$DIR/imported_enums/codes/codes.meh" "$work/reject/codes/codes.meh"
	printf '@mod enum_reject\n@inc ./codes\nfn main() int64\n{\n\tret codes.Status.Missing\n}\n' > "$work/reject/main.meh"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s imported enum fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s imported enum %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/reject/$backend-cache" \
			"$timeout" 20 "$MEHC" build "$work/reject/main.meh" -o "$work/reject/$backend" --force > "$work/reject/$backend.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" != 1 || -e "$work/reject/$backend" ]] ||
			! grep -Fq "$work/reject/main.meh:5:1: error: enum Status has no entry 'Missing'" "$work/reject/$backend.log"; then
			printf 'error: %s unknown enum entry failed without a source-labelled diagnostic\n' "$backend" >&2
			cat "$work/reject/$backend.log" >&2; return 1
		fi
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for imported enums (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'imported enum check: relative modules, constants, fields, arguments, matches, loops and shadowing match both backends; unknown entries are diagnosed\n'
}

check_cross_module_rejections() {
	local label source expected work
	local -a labels sources expected_errors
	labels=(extern-signature)
	sources=(
		'union UnsupportedABIValue { integer:int64; fraction:float64 }; struct UnsupportedABIRecord { value:UnsupportedABIValue }; extern fn Exported(value:UnsupportedABIRecord) int64'
	)
	expected_errors=(
		"Darwin/arm64 direct backend supports scalar and pointer-sized C arguments only for 'helpers.Exported'"
	)
	for ((i=0; i<${#labels[@]}; i++)); do
		label="${labels[$i]}"; source="${sources[$i]}"; work="$TMP/import-reject-$label"
		mkdir -p "$work"
		touch "$work/mehkfile"
		mkdir -p "$work/helpers"
		printf '%s\n' '@mod main' '@inc ./helpers' 'fn main() int64 { ret helpers.Exported(new helpers.UnsupportedABIRecord) }' > "$work/main.meh"
		printf '%s\n' '@mod helpers' "$source" > "$work/helpers/helpers.meh"
		if MEH_BACKEND= MEH_CACHE_DIR="$work/cache" \
			"$MEHC" build "$work/main.meh" -o "$work/app" --force > "$work/build.log" 2>&1; then
			printf 'error: direct backend accepted reachable imported %s function\n' "$label" >&2; return 1
		fi
		if ! grep -Fq "$work/main.meh:3" "$work/build.log" ||
			! grep -Fq "${expected_errors[$i]}" "$work/build.log"; then
			printf 'error: imported %s function failed without the expected direct diagnostic\n' "$label" >&2
			cat "$work/build.log" >&2
			return 1
		fi
	done
	printf 'cross-module rejection check: unsupported signatures fail directly\n'
}

check_c_extern_variant_rejections() {
	local work="$TMP/c-extern-variant-rejections" backend fixture expected rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: C extern variant checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	cat > "$work/argument.meh" <<'EOF'
variant Choice { Number(value:int64); Empty }
extern fn cTakeChoice(value:Choice) int64
fn main() {
	selected = Choice.Number(7)
	_ = cTakeChoice(selected)
}
EOF
	cat > "$work/result.meh" <<'EOF'
variant Choice { Number(value:int64); Empty }
extern fn cReturnChoice() Choice
fn main() {
	returned = cReturnChoice()
	_ = returned
}
EOF
	cat > "$work/nested.meh" <<'EOF'
variant Choice { Number(value:int64); Empty }
struct Wrapped { value:Choice }
extern fn cTakeWrapped(value:Wrapped) int64
fn main() {
	wrapped = new Wrapped{value:Choice.Number(7)}
	_ = cTakeWrapped(wrapped)
}
EOF
	for backend in darwin-arm64 llvm; do
		for fixture in argument result nested; do
			case "$fixture" in
				argument) expected="$work/argument.meh:5:1: error: extern fn 'cTakeChoice' cannot accept tagged variant 'struct Choice' through the C ABI" ;;
				result) expected="$work/result.meh:4:1: error: extern fn 'cReturnChoice' cannot return tagged variant 'struct Choice' through the C ABI" ;;
				nested) expected="$work/nested.meh:6:1: error: extern fn 'cTakeWrapped' cannot accept tagged variant 'struct Wrapped' through the C ABI" ;;
			esac
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$fixture-cache" \
				"$timeout" 60 "$MEHC" build "$work/$fixture.meh" -o "$work/$backend-$fixture" --force \
				> "$work/$backend-$fixture.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$work/$backend-$fixture" ]] || ! grep -Fxq "$expected" "$work/$backend-$fixture.log"; then
				printf 'error: %s accepted a tagged variant across the C ABI or missed its source-labelled diagnostic\n' "$backend" >&2
				cat "$work/$backend-$fixture.log" >&2
				return 1
			fi
		done
	done
	printf 'C extern variant check: LLVM and direct reject variant arguments, results and nested by-value records\n'
}

check_list_globals() {
	check_string_memory global_list_literals "$DIR/global_list_literals.meh" no
	local fixture="$DIR/list_globals/main.meh" backend executable rc work="$TMP/list-globals" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: list global checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'list globals ok\n' > "$work/expected.stdout"
	printf 'list globals stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s list global fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s list global %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for list globals (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'mut unsupported:[]chan[chan[int64]]\nfn main() int64 { ret len(unsupported) }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 20 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" != 0 || ! -x "$work/unsupported" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	printf 'list global check: empty headers, reads, writes, nil reset, append, growth, aliases, imported class lists, bytes, nesting and shadowing match both backends; explicit and imported literals initialise before main\n'
}

check_interface_globals() {
	check_string_memory interface_globals "$DIR/interface_globals.meh" no
	check_string_memory global_callback_calls "$DIR/global_callback_calls.meh" no
	check_marked_output global_callback_imports "$DIR/global_callback_imports/main.meh" no
	check_verbose_direct "$DIR/interface_globals.meh" 0 interface-globals 60
	check_verbose_direct "$DIR/global_callback_calls.meh" 0 global-callback-calls 60
	local work="$TMP/global-callback-visibility" backend rc
	mkdir -p "$work"
	cp -R "$DIR/global_callback_imports/callbacks" "$work/"
	touch "$work/mehkfile"
	printf '@inc callbacks\nfn main() { callbacks.Set(); Callback(7) }\n' > "$work/main.meh"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			gtimeout -k 5 60 "$MEHC" build "$work/main.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" != 1 || -e "$work/$backend" ]] ||
			! grep -Fq "unknown function 'Callback'" "$work/$backend.log" ||
			! grep -Fq "$work/main.meh:2" "$work/$backend.log"; then
			cat "$work/$backend.log" >&2; return 1
		fi
	done
	printf 'global callback visibility: flat imports and calls within their module work; qualified imports preserve source-labelled rejection of bare calls\n'
}

check_class_globals() {
	local fixture="$DIR/class_globals/main.meh" backend executable rc work="$TMP/class-globals" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: class global checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'class globals ok\n' > "$work/expected.stdout"
	printf 'class globals stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s class global fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s class global %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for class globals (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'mut unsupported:[]chan[chan[int64]]\n\nfn main() { unsupported = nil }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 20 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" != 0 || ! -x "$work/unsupported" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	printf 'class global check: default nil, cached pairs, reads, writes, fields, methods, aliases, replacement, nil reset, imports and shadowing match both backends; nested list globals compile\n'
}

check_scalar_globals() {
	local fixture="$DIR/scalar_globals/main.meh" backend backend_lower executable rc work source
	printf 'scalar globals ok\n' > "$TMP/scalar-globals.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/scalar-globals-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/scalar-globals-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/scalar-globals-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/scalar-globals-$backend.stdout" 2> "$TMP/scalar-globals-$backend.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/scalar-globals-$backend.status"
		cmp -s "$TMP/scalar-globals.expected" "$TMP/scalar-globals-$backend.stdout" || {
			printf 'error: %s scalar-global stdout differs from expected bytes\n' "$backend" >&2; return 1;
		}
		[[ ! -s "$TMP/scalar-globals-$backend.stderr" ]] || { printf 'error: %s wrote unexpected scalar-global diagnostics\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/scalar-globals-direct.$suffix" "$TMP/scalar-globals-llvm.$suffix" || {
			printf 'error: direct and LLVM differ for scalar globals (%s)\n' "$suffix" >&2; return 1;
		}
	done
	[[ "$(cat "$TMP/scalar-globals-direct.status")" == 0 ]] || { printf 'error: scalar-global fixture returned non-zero status\n' >&2; return 1; }
	work="$TMP/scalar-global-rejections"; mkdir -p "$work"
	printf '%s\n' 'mut unsupported:[]chan[chan[int64]]' 'fn main() int64 { ret 0 }' > "$work/unused.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" "$MEHC" build "$work/unused.meh" -o "$work/unused" --force
	printf '%s\n' 'mut unsupported:[]chan[chan[int64]]' 'fn main() int64 { unsupported = nil; ret 0 }' > "$work/used.meh"
	if ! MEH_BACKEND= MEH_CACHE_DIR="$work/used-cache" "$MEHC" build "$work/used.meh" -o "$work/used" --force > "$work/used.log" 2>&1 || [[ ! -x "$work/used" ]]; then
		cat "$work/used.log" >&2; return 1
	fi
	printf 'scalar-global check: direct and LLVM match imported reads, writes, zero initialisation and shadowing; nested-channel list globals compile\n'
}

check_zero_division() {
	local label="$1" body="$2" line="$3" backend backend_lower fixture executable location rc
	fixture="$TMP/zero-$label.meh"
	printf 'fn main() int64 {\n\t%s\n\tret int64(value)\n}\n' "$body" > "$fixture"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		location="$fixture"
		if [[ "$backend" == LLVM ]]; then location="source"; fi
		executable="$TMP/zero-$label-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/zero-$label-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/zero-$label-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; ( "$executable" > "$TMP/zero-$label-$backend.stdout" 2> "$TMP/zero-$label-$backend.stderr" ) 2>/dev/null; rc=$?; set -e
		if (( rc == 0 )) || ! grep -Fq "runtime: integer division by zero at $location:$line" "$TMP/zero-$label-$backend.stderr"; then
			printf 'error: %s %s by zero did not fail with its source location\n' "$backend" "$label" >&2
			cat "$TMP/zero-$label-$backend.stderr" >&2
			return 1
		fi
	done
	printf 'zero-divisor check: direct and LLVM %s report the runtime diagnostic at line %s\n' "$label" "$line"
}

check_dynamic_zero_division() {
	check_zero_division dynamic-div $'divisor:int64 = 0\n\tvalue = 1 / divisor' 3
}

check_zero_division_guards() {
	check_zero_division signed-div 'value = 1 / 0' 2
	check_zero_division signed-rem 'value = 1 % 0' 2
	check_zero_division unsigned-div $'value:uint64 = uint64(1) / uint64(0)' 2
	check_dynamic_zero_division
}

# Give standalone scripts in the top-level acceptance sequence named entries.
# This makes them visible to --list, positional selection and checkpoints.
check_driver_map_tuple_values() { MEHC="$MEHC" bash "$DIR/check_map_tuple_values.sh"; }
check_driver_map_scalar_wide_tuple_values() { MEHC="$MEHC" bash "$DIR/check_map_scalar_wide_tuple_values.sh"; }
check_driver_map_managed_tuple_values() { MEHC="$MEHC" bash "$DIR/check_map_managed_tuple_values.sh"; }
check_driver_map_managed_four_word_tuple_value() { MEHC="$MEHC" bash "$DIR/check_map_managed_four_word_tuple_value.sh"; }
check_driver_map_managed_wide_tuple_values() { MEHC="$MEHC" bash "$DIR/check_map_managed_wide_tuple_values.sh"; }
check_driver_manual_managed_wide_map_reads() { MEHC="$MEHC" bash "$DIR/check_manual_managed_wide_map_reads.sh"; }
check_driver_manual_managed_wide_map_writes() { MEHC="$MEHC" bash "$DIR/check_manual_managed_wide_map_writes.sh"; }
check_driver_map_managed_tuple_iteration() { MEHC="$MEHC" bash "$DIR/check_map_managed_tuple_iteration.sh"; }
check_driver_map_scalar_wide_tuple_iteration() { MEHC="$MEHC" bash "$DIR/check_map_scalar_wide_tuple_iteration.sh"; }
check_driver_map_manual_scalar_tuple_values() { MEHC="$MEHC" bash "$DIR/check_map_manual_scalar_tuple_values.sh"; }
check_driver_nested_scalar_tuples() { MEHC="$MEHC" bash "$DIR/check_nested_scalar_tuples.sh"; }
check_driver_nested_scalar_tuple_coroutines() { MEHC="$MEHC" bash "$DIR/check_nested_scalar_tuple_coroutines.sh"; }
check_driver_nested_managed_tuples() { MEHC="$MEHC" bash "$DIR/check_nested_managed_tuples.sh"; }
check_driver_nested_managed_tuple_locals() { MEHC="$MEHC" bash "$DIR/check_nested_managed_tuple_locals.sh"; }
check_driver_nested_managed_tuple_share() { MEHC="$MEHC" bash "$DIR/check_nested_managed_tuple_share.sh"; }
check_driver_tuple_list_elements() { MEHC="$MEHC" bash "$DIR/check_tuple_list_elements.sh"; }
check_driver_affine_resource_lists_llvm() { MEH_BACKEND=llvm gtimeout -k 10 300 sh "$MEH_COMPILER_ROOT/tests/toolchain/affine_resource_lists_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }
check_driver_affine_resource_lists_direct() { MEH_BACKEND= gtimeout -k 10 300 sh "$MEH_COMPILER_ROOT/tests/toolchain/affine_resource_lists_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }
check_driver_affine_resource_maps_llvm() { MEH_BACKEND=llvm gtimeout -k 10 300 sh "$MEH_COMPILER_ROOT/tests/toolchain/affine_resource_maps_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }
check_driver_affine_resource_maps_direct() { MEH_BACKEND= gtimeout -k 10 300 sh "$MEH_COMPILER_ROOT/tests/toolchain/affine_resource_maps_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }
check_driver_affine_resource_channels_llvm() { MEH_BACKEND=llvm gtimeout -k 10 300 sh "$MEH_COMPILER_ROOT/tests/toolchain/affine_resource_channels_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }
check_driver_affine_resource_channels_direct() { MEH_BACKEND= gtimeout -k 10 300 sh "$MEH_COMPILER_ROOT/tests/toolchain/affine_resource_channels_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }
check_driver_managed_pair_channels() { MEHC="$MEHC" bash "$DIR/check_managed_pair_channels.sh"; }
check_driver_scalar_wide_channel_select_range() { MEHC="$MEHC" bash "$DIR/check_scalar_wide_channel_select_range.sh"; }
check_driver_affine_buffer_list() { gtimeout -k 10 300 sh "$MEH_COMPILER_ROOT/tests/toolchain/darwin_arm64_affine_buffer_list_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }
check_driver_interface_tuples() { MEHC="$MEHC" bash "$DIR/check_interface_tuples.sh"; }
check_driver_interface_tuple_local() { MEHC="$MEHC" bash "$DIR/check_interface_tuple_local.sh"; }
check_driver_manual_borrowed_tuple_results() { MEHC="$MEHC" bash "$DIR/check_manual_borrowed_tuple_results.sh"; }
check_driver_function_tuple_signatures() { MEHC="$MEHC" bash "$DIR/check_function_tuple_signatures.sh"; }
check_driver_scalar_unions() { MEHC="$MEHC" bash "$DIR/check_scalar_unions.sh"; }
check_driver_scalar_union_initialisers() { MEHC="$MEHC" bash "$DIR/check_scalar_union_initialisers.sh"; }
check_driver_flat_record_unions() { MEHC="$MEHC" bash "$DIR/check_flat_record_unions.sh"; }
check_driver_record_tuple_callback_arguments() { "$DIR/check_record_tuple_callback_arguments.sh"; }
check_driver_borrowed_record_tuple_callbacks() { "$DIR/check_borrowed_record_tuple_callbacks.sh"; }
check_driver_tuple_closure_captures() { "$DIR/check_tuple_closure_captures.sh"; }
check_driver_bare_collection_output() { "$DIR/check_bare_collection_output.sh"; }
check_driver_manual_wide_tuple_call_transfer() { MEHC="$MEHC" bash "$DIR/check_manual_wide_tuple_call_transfer.sh"; }
check_driver_manual_wide_tuple_closure_capture() { MEHC="$MEHC" bash "$DIR/check_manual_wide_tuple_closure_capture.sh"; }
check_driver_direct_channel_scalar_tuple() { MEHC="$MEHC" bash "$MEH_COMPILER_ROOT/tests/toolchain/direct_channel_scalar_tuple_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"; }

check_numeric_constant_return() { check_numeric constant-return "$DIR/constant_return.meh" 42; }
check_numeric_locals_arithmetic() { check_numeric locals-arithmetic "$DIR/locals_arithmetic.meh" 58; }
check_numeric_rolling_checksum() { check_numeric rolling-checksum "$DIR/rolling_checksum.meh" 245; }
check_zero_division_signed_div() { check_zero_division div 'value = 1 / 0' 2; }
check_zero_division_signed_rem() { check_zero_division rem 'value = 1 % 0' 2; }
check_zero_division_unsigned_div() { check_zero_division unsigned-div 'value:uint64 = uint64(1) / uint64(0)' 2; }
check_zero_division_unsigned_rem() { check_zero_division unsigned-rem 'value:uint64 = uint64(1) % uint64(0)' 2; }
check_zero_division_unsigned_compound_div() { check_zero_division unsigned-compound-div $'value:uint64 = uint64(1)\n\tvalue /= uint64(0)' 3; }
check_zero_division_signed_compound_rem() { check_zero_division signed-compound-rem $'value:int64 = 1\n\tvalue %= 0' 3; }

check_verbose_rolling_checksum() { check_verbose_direct "$DIR/rolling_checksum.meh" 1 object; }
check_verbose_integers() { check_verbose_direct "$DIR/integers.meh" 0 runtime; }
check_verbose_booleans() { check_verbose_direct "$DIR/booleans.meh" 0 boolean-runtime; }
check_verbose_stack_arguments() { check_verbose_direct "$DIR/stack_args_17.meh" 0 stack-arguments-runtime; }
check_verbose_cross_file() { check_verbose_direct "$DIR/cross_file/main.meh" 0 cross-file-runtime; }
check_verbose_cross_module() { check_verbose_direct "$DIR/cross_module/main.meh" 0 cross-module-runtime; }
check_verbose_scalar_globals() { check_verbose_direct "$DIR/scalar_globals/main.meh" 0 scalar-globals-runtime; }
check_verbose_local_lists() { check_verbose_direct "$DIR/local_lists.meh" 0 local-lists-runtime; }
check_verbose_list_calls() { check_verbose_direct "$DIR/list_calls.meh" 0 list-calls-runtime; }
check_verbose_condition_loops() { check_verbose_direct "$DIR/condition_loops.meh" 0 condition-loops-runtime 60; }
check_verbose_map_list_append() { check_verbose_direct "$DIR/map_list_append.meh" 0 map-list-append-runtime 60; }
check_verbose_map_lengths() { check_verbose_direct "$DIR/map_lengths.meh" 0 map-lengths-runtime 60; }
check_verbose_imported_function_values() { check_verbose_direct "$DIR/imported_function_values/main.meh" 0 imported-function-values-runtime 60; }
check_verbose_buffers() { check_verbose_direct "$DIR/buffers.meh" 0 buffers-runtime 60; }
check_verbose_raw_wrap() { check_verbose_direct "$DIR/raw_wrap.meh" 0 raw-wrap-runtime 60; }
check_verbose_string_globals() { check_verbose_direct "$DIR/string_globals/main.meh" 0 string-globals-runtime 60; }
check_verbose_compact_results() { check_verbose_direct "$DIR/compact_results.meh" 0 compact-results-runtime 60; }
check_verbose_value_match() { check_verbose_direct "$DIR/value_match.meh" 0 value-match-runtime 60; }
check_verbose_result_match() { check_verbose_direct "$DIR/result_match.meh" 0 result-match-runtime 60; }
check_verbose_boolean_strings() { check_verbose_direct "$DIR/boolean_strings.meh" 0 boolean-strings-runtime 60; }
check_verbose_branch_scopes() { check_verbose_direct "$DIR/branch_scopes.meh" 0 branch-scopes-runtime 60; }
check_verbose_defers() { check_verbose_direct "$DIR/defers.meh" 0 defers-runtime 60; }
check_verbose_discarded_calls() { check_verbose_direct "$DIR/discarded_calls.meh" 0 discarded-calls-runtime 60; }
check_verbose_checksums() { check_verbose_direct "$DIR/checksums.meh" 0 checksums-runtime 60; }
check_verbose_map_lookup_results() { check_verbose_direct "$DIR/map_lookup_results.meh" 0 map-lookup-results-runtime 60; }
check_verbose_map_iteration() { check_verbose_direct "$DIR/map_iteration.meh" 0 map-iteration-runtime 60; }
check_verbose_interface_multi_results() { check_verbose_direct "$DIR/interface_multi_results.meh" 0 interface-multi-results-runtime 60; }
check_verbose_void_main_args() { check_verbose_direct "$DIR/void_main_args.meh" 0 void-main-runtime 60; }
check_verbose_captured_closures() { check_verbose_direct "$DIR/captured_closures.meh" 0 captured-closures-runtime 60; }
check_verbose_interface_results() { check_verbose_direct "$DIR/interface_results.meh" 0 interface-results-runtime 60; }
check_verbose_constructor_interfaces() { check_verbose_direct "$DIR/constructor_interfaces.meh" 0 constructor-interfaces-runtime 60; }
check_verbose_class_destruction() { check_verbose_direct "$DIR/class_destruction.meh" 0 class-destruction-runtime 60; }
check_verbose_string_field_ownership() { check_verbose_direct "$DIR/string_field_ownership.meh" 0 string-field-ownership-runtime 60; }
