check_string_iteration_ascii() {
	local fixture="$DIR/string_iteration_ascii.meh" object="$TMP/string-iteration-ascii.o" tsan_object="$TMP/string-iteration-ascii-tsan.o" timeout nm symbols all disassembly
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: ASCII string iteration check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output string_iteration_ascii "$fixture" no source-runtime
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/string-iteration-ascii-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/string-iteration-ascii-object.build.log" 2>&1; then
		cat "$TMP/string-iteration-ascii-object.build.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/string-iteration-ascii-object.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/string-iteration-ascii-object.disassembly-all"
	symbols="$TMP/string-iteration-ascii-object.symbols"
	all="$TMP/string-iteration-ascii-object.disassembly-all"
	disassembly="$TMP/string-iteration-ascii-asciiIterationSum.disassembly"
	slice_object_symbol "$symbols" asciiIterationSum "$all" "$disassembly" || return 1
	grep -Eiq '[[:space:]]ldrb[[:space:]]' "$disassembly" || {
		printf 'error: direct ASCII string iteration did not load the next byte directly\n' >&2; return 1;
	}
	grep -Eiq '[[:space:]](tbz|tbnz)[[:space:]]' "$disassembly" || {
		printf 'error: direct ASCII string iteration did not branch on the byte high bit\n' >&2; return 1;
	}
	grep -Eq 'ARM64_RELOC_BRANCH26[[:space:]]+_mehfn\.strNextRune' "$disassembly" || {
		printf 'error: direct ASCII string iteration omitted the non-ASCII strNextRune fallback\n' >&2; return 1;
	}
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/string-iteration-ascii-tsan-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$tsan_object" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
		--static-runtime --static-stdlib --sanitize=thread --force > "$TMP/string-iteration-ascii-tsan-object.build.log" 2>&1; then
		cat "$TMP/string-iteration-ascii-tsan-object.build.log" >&2; return 1
	fi
	"$nm" -n -g --defined-only "$tsan_object" > "$TMP/string-iteration-ascii-tsan-object.symbols"
	"$OBJDUMP" -dr "$tsan_object" > "$TMP/string-iteration-ascii-tsan-object.disassembly-all"
	disassembly="$TMP/string-iteration-ascii-tsan-asciiIterationSum.disassembly"
	slice_object_symbol "$TMP/string-iteration-ascii-tsan-object.symbols" asciiIterationSum \
		"$TMP/string-iteration-ascii-tsan-object.disassembly-all" "$disassembly" || return 1
	grep -Eq 'ARM64_RELOC_BRANCH26[[:space:]]+_mehfn\.strNextRune' "$disassembly" || {
		printf 'error: TSan direct string iteration omitted the strNextRune fallback\n' >&2; return 1;
	}
	if grep -Eiq '[[:space:]]ldrb[[:space:]]' "$disassembly" && grep -Eiq '[[:space:]](tbz|tbnz)[[:space:]]' "$disassembly"; then
		printf 'error: TSan direct string iteration unexpectedly enabled the ASCII byte fast path\n' >&2; return 1;
	fi
	printf 'ASCII string iteration check: raw-byte fast path preserves UTF-8 fallback and paired decoding semantics\n'
}

check_channel_loops() {
	MEH_ARENA=1 MEH_ARENA_SIZE=1536 MEHPROCS=10 check_marked_output channel_range_stack_migration "$DIR/channel_range_stack_migration.meh" yes source-runtime
	MEHPROCS=1 check_string_memory channel_loops "$DIR/channel_loops.meh" yes source-runtime
	MEHPROCS=10 check_built_memory channel_loops
	check_verbose_direct "$DIR/channel_loops.meh" 0 channel-loops 60
	check_marked_output channel_record_loops "$DIR/channel_record_loops.meh" no source-runtime "" "" yes
	printf 'channel loop check: nested-channel record elements execute and release their handles on both backends\n'
}

check_interface_channels() {
	MEHPROCS=1 check_string_memory interface_channels "$DIR/interface_channels.meh" yes source-runtime
	MEHPROCS=10 check_built_memory interface_channels
	check_verbose_direct "$DIR/interface_channels.meh" 0 interface-channels 60
}

check_managed_interface_channel_tuple() {
	local expected_stdout="$TMP/managed-interface-channel.expected.stdout"
	local expected_stderr="$TMP/managed-interface-channel.expected.stderr"
	printf 'managed interface channel tuple ok: 2\n' > "$expected_stdout"
	: > "$expected_stderr"
	check_marked_output managed_interface_channel_tuple "$DIR/managed_interface_channel_tuple.meh" no source-runtime \
		"$expected_stdout" "$expected_stderr" yes
}

check_record_channels() {
	MEH_ARENA=1 MEH_ARENA_SIZE=1536 MEHPROCS=10 check_marked_output channel_stack_migration "$DIR/channel_stack_migration.meh" yes source-runtime
	MEHPROCS=1 check_string_memory record_channels "$DIR/record_channels.meh" yes source-runtime
	MEHPROCS=10 check_built_memory record_channels
	check_verbose_direct "$DIR/record_channels.meh" 0 record-channels 60
	local work="$TMP/record-channel-object"
	mkdir -p "$work"
	printf 'struct ChannelRecord { channel:chan[int64] }\nfn use() { c = new(chan[ChannelRecord], 1); free(c) }\nfn main() { use() }\n' > "$work/record.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/record-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/record.meh" -o "$work/record.o" --force > "$work/record.log" 2>&1 || {
		cat "$work/record.log" >&2; return 1;
	}
	[[ -s "$work/record.o" ]] || { cat "$work/record.log" >&2; return 1; }
	sed 's/fn main() { use() }/fn main() { println("unused record channel") }/' "$work/record.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	printf 'record channel check: nested-channel record elements compile; unused channel helpers do not block compilation\n'
}

check_coroutine_calls() {
	local wrapper_object="$TMP/coroutine-calls-wrapper.o" wrapper_disassembly="$TMP/coroutine-calls-wrapper.disassembly"
	check_marked_output coroutine_calls
	check_string_memory coroutine_memory
	local work="$TMP/coroutine-rejection" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/coroutine-wrapper-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$DIR/coroutine_calls.meh" -o "$wrapper_object" --force > "$TMP/coroutine-wrapper-build.log" 2>&1 || {
		cat "$TMP/coroutine-wrapper-build.log" >&2; return 1;
	}
	"$OBJDUMP" -d "$wrapper_object" > "$wrapper_disassembly"
	grep -Eq '[[:space:]]b[[:space:]]+0x[[:xdigit:]]+[[:space:]]+<_coroutineNumber>' "$wrapper_disassembly" || {
		printf 'error: cleanup-free coroutine wrapper does not tail-branch to its worker\n' >&2
		cat "$wrapper_disassembly" >&2; return 1;
	}
	mkdir -p "$work"
	cat > "$work/unsupported.meh" <<'EOF'
fn Worker(value:int64) int64 { ret value }
fn ignored()
{
	handle = co Worker(1)
	wait(handle)
}
fn main() { ignored() }
EOF
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/reject-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/unsupported.meh" -o "$work/rejected.o" --force > "$work/rejected.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/rejected.o" ]] || \
		! grep -Fq "coroutine call with supported scalar or reference arguments for 'Worker'" "$work/rejected.log" || \
		! grep -Fq "$work/unsupported.meh:4" "$work/rejected.log"; then
		cat "$work/rejected.log" >&2; return 1
	fi
	sed 's/fn main() { ignored() }/fn main() { println("unused coroutine") }/' "$work/unsupported.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1
	}
	printf 'coroutine wrapper check: cleanup-free register arguments tail-branch; unsupported results are source-labelled and unused calls do not block compilation\n'
}
check_coroutine_handle_defer_cells() {
	gtimeout -k 10 900 sh "$MEH_COMPILER_ROOT/tests/toolchain/coroutine_handle_defer_cells_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
}
check_coroutine_burst_loops() {
	local expected="$TMP/coroutine-burst-loops.expected"
	printf 'coroutine burst loops 4 4 6\n' > "$expected"
	check_marked_output coroutine_burst_loops "$DIR/coroutine_burst_loops.meh" no '' "$expected"
	check_verbose_direct "$DIR/coroutine_burst_loops.meh" 0 coroutine-burst-loops 60
}
check_coroutine_float_arguments() {
	check_string_memory coroutine_float_arguments "$DIR/coroutine_float_arguments.meh" no
	check_verbose_direct "$DIR/coroutine_float_arguments.meh" 0 coroutine-float-arguments 60
}
check_coroutine_methods() {
	MEHPROCS=1 check_string_memory coroutine_methods "$DIR/coroutine_methods.meh" yes source-runtime
	MEHPROCS=10 check_built_memory coroutine_methods
	check_verbose_direct "$DIR/coroutine_methods.meh" 0 coroutine-methods 60
	local kind backend fixture diagnostic work="$TMP/coroutine-method-rejection" rc
	mkdir -p "$work"
	for kind in borrow pooled; do
		fixture="$MEH_COMPILER_ROOT/tests/reject/${kind}_method_coroutine_escape.meh"
		diagnostic='pooled value cannot escape through detached coroutine'
		if [[ "$kind" == borrow ]]; then diagnostic='borrowed value cannot escape through detached coroutine'; fi
		for backend in llvm darwin-arm64; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$kind-$backend-cache" \
				gtimeout -k 5 20 "$MEHC" build "$fixture" -o "$work/$kind-$backend" --force > "$work/$kind-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 && ! -e "$work/$kind-$backend" ]] && \
				grep -Fq "$diagnostic" "$work/$kind-$backend.log" && \
				grep -Fq ':10:1: error:' "$work/$kind-$backend.log" || {
				cat "$work/$kind-$backend.log" >&2; return 1;
			}
		done
	done
	printf 'coroutine method rejection check: borrowed and pooled arguments remain source-labelled\n'
}
check_coroutine_functions() {
	MEHPROCS=1 check_string_memory coroutine_functions "$DIR/coroutine_functions.meh" yes source-runtime
	MEHPROCS=10 check_built_memory coroutine_functions
	check_verbose_direct "$DIR/coroutine_functions.meh" 0 coroutine-functions 60
	local work="$TMP/coroutine-function-rejection" backend rc
	mkdir -p "$work"
	for backend in llvm darwin-arm64; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			gtimeout -k 5 20 "$MEHC" build "$MEH_COMPILER_ROOT/tests/reject/detached_function_coroutine_capture.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		[[ "$rc" == 1 && ! -e "$work/$backend" ]] && \
			grep -Fq 'mutable value cannot escape through detached coroutine' "$work/$backend.log" && \
			grep -Fq ':7:1: error:' "$work/$backend.log" || { cat "$work/$backend.log" >&2; return 1; }
	done
	printf 'fn ignored() {\n\tcallback = fn () int64 { ret 1 }; handle = co callback(); wait(handle)\n}\nfn main() { ignored() }\n' > "$work/results.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/results-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/results.meh" -o "$work/results.o" --force > "$work/results.log" 2>&1
	rc=$?
	set -e
	[[ "$rc" == 1 && ! -e "$work/results.o" ]] && \
		grep -Fq 'coroutine call with supported scalar or reference arguments' "$work/results.log" && \
		grep -Fq "$work/results.meh:2" "$work/results.log" || { cat "$work/results.log" >&2; return 1; }
	sed 's/fn main().*/fn main() { println("unused coroutine function") }/' "$work/results.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	printf 'coroutine function rejection check: captured callables and unsupported results are source-labelled; unused calls do not block compilation\n'
}
check_record_interfaces() {
	MEHPROCS=1 check_string_memory record_interfaces "$DIR/record_interfaces.meh" yes source-runtime
	MEHPROCS=10 check_built_memory record_interfaces
	check_verbose_direct "$DIR/record_interfaces.meh" 0 record-interfaces 60
}
check_record_map_iteration() {
	MEHPROCS=1 check_string_memory record_map_iteration "$DIR/record_map_iteration.meh" yes source-runtime
	MEHPROCS=10 check_built_memory record_map_iteration
	check_verbose_direct "$DIR/record_map_iteration.meh" 0 record-map-iteration 60
}
check_any_map_iteration() {
	MEHPROCS=1 check_string_memory any_map_iteration "$DIR/any_map_iteration.meh" yes source-runtime
	MEHPROCS=10 check_built_memory any_map_iteration
	check_verbose_direct "$DIR/any_map_iteration.meh" 0 any-map-iteration 60
}
check_any_records() {
	MEHPROCS=1 check_string_memory any_records "$DIR/any_records.meh" yes source-runtime
	MEHPROCS=10 check_built_memory any_records
	check_verbose_direct "$DIR/any_records.meh" 0 any-records 60
}
check_any_interfaces() {
	MEHPROCS=1 check_string_memory any_interfaces "$DIR/any_interfaces.meh" yes source-runtime
	MEHPROCS=10 check_built_memory any_interfaces
	check_verbose_direct "$DIR/any_interfaces.meh" 0 any-interfaces 60
}
check_interface_maps() {
	MEHPROCS=1 check_string_memory interface_maps "$DIR/interface_maps.meh" yes source-runtime
	MEHPROCS=10 check_built_memory interface_maps
	check_verbose_direct "$DIR/interface_maps.meh" 0 interface-maps 60
}
check_map_sets() {
	MEHPROCS=1 check_string_memory map_sets "$DIR/map_sets.meh" yes source-runtime
	MEHPROCS=10 check_built_memory map_sets
	check_verbose_direct "$DIR/map_sets.meh" 0 map-sets 60
}
check_error_map_keys() {
	MEHPROCS=1 check_string_memory error_map_keys "$DIR/error_map_keys.meh" yes source-runtime
	MEHPROCS=10 check_built_memory error_map_keys
	check_verbose_direct "$DIR/error_map_keys.meh" 0 error-map-keys 60
}
check_literal_pool() {
	MEHPROCS=1 check_string_memory literal_pool "$DIR/literal_pool/main.meh" yes source-runtime
	MEHPROCS=10 check_built_memory literal_pool
	check_verbose_direct "$DIR/literal_pool/main.meh" 0 literal-pool 60
}
check_channel_maps() {
	MEHPROCS=1 check_string_memory channel_maps "$DIR/channel_maps.meh" yes source-runtime
	MEHPROCS=10 check_built_memory channel_maps
	check_verbose_direct "$DIR/channel_maps.meh" 0 channel-maps 60
}
check_top_level() {
	MEHPROCS=1 check_string_memory top_level "$DIR/top_level.meh" yes source-runtime
	MEHPROCS=10 check_built_memory top_level
	check_verbose_direct "$DIR/top_level.meh" 0 top-level 60
	local work="$TMP/top-level-rejection" rc
	mkdir -p "$work"
	printf 'println("before unsupported local")\nvalues:[]chan[chan[int64]] = nil\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/reject-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unsupported.meh" -o "$work/rejected.o" --force > "$work/rejected.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/rejected.o" ]]; then cat "$work/rejected.log" >&2; return 1; fi
	printf 'fn ignored(values:[]chan[chan[int64]]) { nil }\nprintln("unused unsupported script helper")\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	: > "$work/library.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/library-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/library.meh" -o "$work/library.o" --force > "$work/library.log" 2>&1 || {
		cat "$work/library.log" >&2; return 1;
	}
	[[ -s "$work/library.o" ]] || return 1
	printf 'top-level check: nested-channel script locals compile; unused helpers do not block compilation\n'
}
check_native_links() {
	check_marked_output native_links "$DIR/native_links.meh" yes source-runtime
	check_verbose_direct "$DIR/native_links.meh" 0 native-links 60
}
check_static_libraries() {
	local root
	root="$MEH_COMPILER_ROOT"
	gtimeout -k 10 600 sh "$root/tests/toolchain/darwin_arm64_static_library_test.sh" "$MEHC" "$root/stdlib"
}
check_interface_library_abi() {
	local root
	root="$MEH_COMPILER_ROOT"
	gtimeout -k 10 300 sh "$root/tests/toolchain/darwin_arm64_interface_library_abi_test.sh" "$MEHC" "$root/stdlib"
}
check_record_library_abi() {
	local root
	root="$MEH_COMPILER_ROOT"
	gtimeout -k 10 300 sh "$root/tests/toolchain/darwin_arm64_record_library_abi_test.sh" "$MEHC" "$root/stdlib"
}
check_shared_record_library_abi() {
	local root
	root="$MEH_COMPILER_ROOT"
	MEH_RECORD_LIBRARY_KIND=shared gtimeout -k 10 300 sh "$root/tests/toolchain/darwin_arm64_record_library_abi_test.sh" "$MEHC" "$root/stdlib"
}
check_shared_providers() {
	local root script="$1" llvm_pid direct_pid failed=0 logs
	root="$MEH_COMPILER_ROOT"
	if [[ "${MEH_LIBRARY_TEST_JOBS:-2}" == 1 ]]; then
		MEH_SHARED_BACKEND=llvm gtimeout -k 10 300 sh "$root/tests/toolchain/$script" "$MEHC" "$root/stdlib"
		MEH_SHARED_BACKEND=darwin-arm64 gtimeout -k 10 300 sh "$root/tests/toolchain/$script" "$MEHC" "$root/stdlib"
		return
	fi
	logs="$(mktemp -d "$TMP/shared-providers.XXXXXX")"
	MEH_SHARED_BACKEND=llvm gtimeout -k 10 300 sh "$root/tests/toolchain/$script" "$MEHC" "$root/stdlib" > "$logs/llvm" 2>&1 & llvm_pid=$!
	MEH_SHARED_BACKEND=darwin-arm64 gtimeout -k 10 300 sh "$root/tests/toolchain/$script" "$MEHC" "$root/stdlib" > "$logs/direct" 2>&1 & direct_pid=$!
	wait "$llvm_pid" || failed=1
	wait "$direct_pid" || failed=1
	cat "$logs/llvm" "$logs/direct"
	return "$failed"
}
check_shared_library_c_abi() {
	check_shared_providers llvm_shared_library_c_abi_test.sh
}
check_dynlib_arguments() {
	check_shared_providers darwin_arm64_dynlib_arguments_test.sh
}
check_temporary_list_append() {
	MEHPROCS=1 check_string_memory temporary_list_append "$DIR/temporary_list_append.meh" yes source-runtime
	MEHPROCS=10 check_built_memory temporary_list_append
	check_verbose_direct "$DIR/temporary_list_append.meh" 0 temporary-list-append 60
}
check_record_list_append() {
	MEHPROCS=1 check_string_memory record_list_append "$DIR/record_list_append.meh" yes source-runtime
	MEHPROCS=10 check_built_memory record_list_append
	check_marked_output record_list_append_imports "$DIR/record_list_append_imports/main.meh" yes source-runtime
	check_verbose_direct "$DIR/record_list_append.meh" 0 record-list-append 60
}
check_module_namespaces() {
	check_marked_output module_namespaces "$DIR/module_namespaces/main.meh" yes source-runtime
	check_verbose_direct "$DIR/module_namespaces/main.meh" 0 module-namespaces 60
}
check_class_comparison_lifetimes() {
	MEHPROCS=1 check_string_memory class_comparison_lifetimes "$DIR/class_comparison_lifetimes.meh" yes source-runtime
	MEHPROCS=10 check_built_memory class_comparison_lifetimes
	check_verbose_direct "$DIR/class_comparison_lifetimes.meh" 0 class-comparison-lifetimes 60
}
check_nil_comparison_lifetimes() {
	MEHPROCS=1 check_string_memory nil_comparison_lifetimes "$DIR/nil_comparison_lifetimes.meh" yes source-runtime
	MEHPROCS=10 check_built_memory nil_comparison_lifetimes
	check_verbose_direct "$DIR/nil_comparison_lifetimes.meh" 0 nil-comparison-lifetimes 60
	check_manual_nil_guard_lifetimes
}

check_manual_nil_guard_lifetimes() {
	check_marked_output manual_nil_guard_lifetime "$DIR/manual_nil_guard_lifetime.meh" yes "" "" "" yes
	check_manual_nil_guard_diagnostics
}

check_manual_nil_guard_diagnostics() {
	local work="$TMP/manual-nil-guard" fixture="$DIR/manual_nil_guard_moved/main.meh" backend rc
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		set +e
		driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 60 "$MEHC" check "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		[[ "$rc" == 1 ]] && grep -Fq "use of moved value 'value'" "$work/$backend.log" && \
			grep -Fq "$fixture:9" "$work/$backend.log" && \
			[[ "$(grep -Fc 'error:' "$work/$backend.log")" == 1 ]] || { cat "$work/$backend.log" >&2; return 1; }
	done
	printf 'manual nil guard check: borrowed reads and explicit destruction pass; use after free retains source diagnostics\n'
}
check_print_formats() {
	NO_COLOR=1 check_marked_output print_formats "$DIR/print_formats.meh" yes source-runtime "$DIR/print_formats.stdout" "$DIR/print_formats.stderr"
	local work="$TMP/print_formats" backend mode
	cat "$DIR/print_formats.stdout" "$DIR/print_formats.stderr" > "$work/expected.terminal"
	for backend in darwin-arm64 llvm; do
		for mode in ansi no-colour; do
			if ! (
				unset NO_COLOR
				if [[ "$mode" == no-colour ]]; then export NO_COLOR=1; fi
				# Avoid echoing EOF before the child disables terminal input echo.
				sleep 2 | gtimeout -k 2 10 /usr/bin/script -q /dev/null sh -c 'stty -onlcr -echo; exec "$1"' sh "$work/$backend"
			) > "$work/$backend-$mode.stdout" 2> "$work/$backend-$mode.stderr"; then
				cat "$work/$backend-$mode.stdout" "$work/$backend-$mode.stderr" >&2; return 1
			fi
			[[ ! -s "$work/$backend-$mode.stderr" ]] || { cat "$work/$backend-$mode.stderr" >&2; return 1; }
			if [[ "$mode" == no-colour ]]; then
				cmp -s "$work/expected.terminal" "$work/$backend-$mode.stdout" || { printf 'error: %s NO_COLOR terminal output differs\n' "$backend" >&2; cat "$work/$backend-$mode.stdout" >&2; return 1; }
			else
				grep -Fq $'\033[31m' "$work/$backend-$mode.stdout" && grep -Fq $'\033[48;5;17m' "$work/$backend-$mode.stdout" || { printf 'error: %s terminal colour codes missing\n' "$backend" >&2; return 1; }
			fi
		done
	done
	cmp -s "$work/darwin-arm64-ansi.stdout" "$work/llvm-ansi.stdout" || { printf 'error: direct and LLVM terminal colour output differs\n' >&2; diff -u "$work/llvm-ansi.stdout" "$work/darwin-arm64-ansi.stdout" >&2; return 1; }
	NO_COLOR=1 MEHPROCS=1 check_string_memory print_format_memory "$DIR/print_format_memory.meh" yes source-runtime
	NO_COLOR=1 MEHPROCS=10 check_built_memory print_format_memory
	check_verbose_direct "$DIR/print_formats.meh" 0 print-formats 60
}
check_any_lists() {
	MEHPROCS=1 check_string_memory any_lists "$DIR/any_lists.meh" yes source-runtime
	MEHPROCS=10 check_built_memory any_lists
	check_verbose_direct "$DIR/any_lists.meh" 0 any-lists 60
	local work="$TMP/any-list-rejection" rc
	mkdir -p "$work"
	printf 'struct Unsupported { channels:[]chan[chan[int64]] }\nfn ignored() { values:[]any = [new Unsupported] }\nfn main() { ignored() }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/rejected-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/rejected.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/rejected.log" >&2; return 1; fi
	sed 's/fn main().*/fn main() { println("unused unsupported any list") }/' "$work/unsupported.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	printf 'any list check: nested-channel record payloads compile; unused lists do not block compilation\n'
}
check_runtime_lifecycle() {
	gtimeout -k 10 600 sh "$MEH_COMPILER_ROOT/tests/toolchain/darwin_arm64_runtime_lifecycle_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
}

check_benchmark_worker_identity() {
	local fixture="$DIR/benchmark_worker_identity.meh" timeout backend objdump worker_assembly
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: benchmark worker-identity check requires timeout or gtimeout\n' >&2; return 1; }
	printf 'benchmark worker identity ok\n' > "$TMP/benchmark-worker-identity.expected"
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$TMP/benchmark-worker-identity-$backend-cache" \
			"$timeout" -k 5 60 "$MEHC" build "$fixture" --runtime full \
			--static-runtime --static-stdlib --stdlib "$MEH_COMPILER_ROOT/stdlib" \
			-o "$TMP/benchmark-worker-identity-$backend" --force
		if [[ "$backend" == darwin-arm64 ]]; then
			objdump="$(command -v llvm-objdump || true)"
			[[ -n "$objdump" ]] || { printf 'error: benchmark worker-identity check requires llvm-objdump\n' >&2; return 1; }
			worker_assembly="$("$objdump" -d --disassemble-symbols=_WorkerIdentity "$TMP/benchmark-worker-identity-$backend")"
			grep -Fq 'benchmark.CoroWorkerIdentity' <<< "$worker_assembly" &&
				! grep -Fq 'coroScope' <<< "$worker_assembly" || {
				printf 'error: worker identity calls must not allocate an empty coroutine scope\n' >&2
				return 1
			}
		fi
		MEHPROCS=1 "$timeout" -k 5 10 "$TMP/benchmark-worker-identity-$backend" \
			> "$TMP/benchmark-worker-identity-$backend.stdout" \
			2> "$TMP/benchmark-worker-identity-$backend.stderr" || {
			cat "$TMP/benchmark-worker-identity-$backend.stdout" \
				"$TMP/benchmark-worker-identity-$backend.stderr" >&2
			return 1
		}
		cmp -s "$TMP/benchmark-worker-identity.expected" \
			"$TMP/benchmark-worker-identity-$backend.stdout" &&
			[[ ! -s "$TMP/benchmark-worker-identity-$backend.stderr" ]] || return 1
	done
	printf 'benchmark worker identity check: disabled native workers share the runtime identity state on both backends\n'
}

check_borrowed_record_coroutines() {
	local work="$TMP/borrowed_record_coroutines" backend
	MEHPROCS=1 check_marked_output borrowed_record_coroutines "$DIR/borrowed-record-coroutines.meh" no source-runtime
	for backend in darwin-arm64 llvm; do
		MEHPROCS=4 gtimeout -k 2 10 "$work/$backend" > "$work/$backend.four.stdout" 2> "$work/$backend.four.stderr" || {
			cat "$work/$backend.four.stdout" "$work/$backend.four.stderr" >&2; return 1;
		}
		cmp -s "$work/expected.stdout" "$work/$backend.four.stdout" && \
			cmp -s "$work/expected.stderr" "$work/$backend.four.stderr" || return 1
	done
	printf 'borrowed record coroutine check: shared identity, nested fields, forwarding and temporary cleanup match with one/four workers\n'
}

check_manual_record_coroutines() {
	local work="$TMP/manual_record_coroutines" backend
	MEHPROCS=1 check_marked_output manual_record_coroutines "$DIR/manual-record-coroutines.meh" yes source-runtime
	for backend in darwin-arm64 llvm; do
		MEHPROCS=4 gtimeout -k 2 10 "$work/$backend" > "$work/$backend.four.stdout" 2> "$work/$backend.four.stderr" || {
			cat "$work/$backend.four.stdout" "$work/$backend.four.stderr" >&2; return 1;
		}
		cmp -s "$work/expected.stdout" "$work/$backend.four.stdout" && \
			cmp -s "$work/expected.stderr" "$work/$backend.four.stderr" || return 1
	done
	printf 'manual record coroutine check: take, borrow and temporary cleanup match with one/four workers\n'
}

check_coroutine_records() {
	MEHPROCS=1 check_string_memory coroutine_records "$DIR/coroutine_records.meh" yes source-runtime
	MEHPROCS=10 check_built_memory coroutine_records
	check_verbose_direct "$DIR/coroutine_records.meh" 0 coroutine-records 60
	check_borrowed_record_coroutines
	check_manual_record_coroutines
}
check_coroutine_pairs() {
	MEHPROCS=1 check_string_memory coroutine_pairs "$DIR/coroutine_pairs.meh" yes source-runtime
	MEHPROCS=10 check_built_memory coroutine_pairs
	check_verbose_direct "$DIR/coroutine_pairs.meh" 0 coroutine-pairs 60
}
check_coroutine_interfaces() {
	MEHPROCS=1 check_string_memory coroutine_interfaces "$DIR/coroutine_interfaces.meh" yes source-runtime
	MEHPROCS=10 check_built_memory coroutine_interfaces
	check_verbose_direct "$DIR/coroutine_interfaces.meh" 0 coroutine-interfaces 60
	local work="$TMP/interface-coroutine-rejection" rc
	mkdir -p "$work"
	printf 'interface ResultTask { fn run() int64 }\nclass ResultBox { fn run() int64 { ret 1 } }\nfn ignored() { worker:ResultTask = new ResultBox; handle = co worker.run(); wait(handle) }\nfn main() { ignored() }\n' > "$work/results.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/results-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/results.meh" -o "$work/results.o" --force > "$work/results.log" 2>&1
	rc=$?
	set -e
	[[ "$rc" == 1 && ! -e "$work/results.o" ]] && \
		grep -Fq "arguments for 'run'" "$work/results.log" && \
		grep -Fq "$work/results.meh:3" "$work/results.log" || { cat "$work/results.log" >&2; return 1; }
	sed 's/fn main().*/fn main() { println("unused interface coroutine") }/' "$work/results.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	printf 'interface coroutine rejection check: unsupported results are source-labelled; unused calls do not block compilation\n'
}
check_qualified_coroutines() {
	local fixture="$DIR/qualified_coroutines/main.meh" work="$TMP/qualified-coroutine-rejection" rc
	MEHPROCS=1 check_string_memory qualified_coroutines "$fixture" yes source-runtime
	MEHPROCS=10 check_built_memory qualified_coroutines
	check_verbose_direct "$fixture" 0 qualified-coroutines 60
	mkdir -p "$work"
	cp -R "$DIR/qualified_coroutines/workers" "$work/workers"
	printf '@inc ./workers\nfn ignored() { handle = co workers.Number(1); wait(handle) }\nfn main() { ignored() }\n' > "$work/results.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/results-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/results.meh" -o "$work/results.o" --force > "$work/results.log" 2>&1
	rc=$?
	set -e
	[[ "$rc" == 1 && ! -e "$work/results.o" ]] && \
		grep -Fq 'coroutine call with supported scalar or reference arguments' "$work/results.log" && \
		grep -Fq "$work/results.meh:2" "$work/results.log" || { cat "$work/results.log" >&2; return 1; }
	sed 's/fn main().*/fn main() { println("unused qualified coroutine") }/' "$work/results.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	printf 'qualified coroutine rejection check: unsupported results are source-labelled; unused calls do not block compilation\n'
}
check_pool_blocks() {
	check_marked_output pool_blocks
	check_string_memory pool_memory
	local work="$TMP/pool-rejection" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/unsupported.meh" <<'EOF'
class Unsupported
{
	channel:chan[chan[int64]]
	fn init() { self.channel = new(chan[chan[int64]], 1) }
}
fn ignored()
{
	pool
	{
		item = new Unsupported
	}
}
fn main() { ignored() }
EOF
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/reject-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/unsupported.meh" -o "$work/rejected.o" --force > "$work/rejected.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/rejected.o" ]]; then cat "$work/rejected.log" >&2; return 1; fi
	sed 's/fn main() { ignored() }/fn main() { println("unused pool") }/' "$work/unsupported.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1
	}
	printf 'pool check: nested-channel allocation in a pooled initializer compiles; unused pools do not block compilation\n'
}
check_map_read_lifetimes() {
	check_marked_output map_read_lifetimes
	check_string_memory map_key_memory
	check_string_memory map_read_memory
}

check_list_index_lifetimes() {
	check_marked_output list_index_lifetimes
	check_string_memory list_index_memory
	check_marked_output list_operation_lifetimes
	check_string_memory list_operation_memory
	check_marked_output typed_list_closures
	check_marked_output list_append_receivers
	check_string_memory list_append_memory
	check_marked_output borrowed_parameter_reassignment
	check_marked_output borrowed_record_parameter_reassignment "" no source-runtime "" "" yes
	check_plain_struct_lists
}

check_any_lifetimes() {
	check_marked_output any_lifetimes
	check_string_memory any_local_memory
	check_string_memory any_call_memory
	check_string_memory any_key_memory
	check_string_memory any_map_memory
}

check_interface_local_lifetimes() {
	check_marked_output interface_local_lifetimes
	check_marked_output interface_argument_lifetimes
	check_marked_output interface_parent_lifetimes
	check_marked_output interface_free_fields
	check_marked_output manual_interface_local_lifetimes "$DIR/manual_interface_local_lifetimes.meh"
	check_manual_interface_local_sanitizers
	check_string_memory interface_parent_memory
	check_string_memory interface_local_memory
	check_verbose_direct "$DIR/interface_local_lifetimes.meh" 0 interface-local-lifetimes-runtime 60
}

check_manual_interface_local_sanitizers() {
	local work="$TMP/manual-interface-local-sanitizers" timeout sanitizer backend executable rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: manual interface local sanitizers require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'manual interface local lifetimes ok\n' > "$work/expected.stdout"
	printf 'manual interface local lifetimes stderr ok\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 5 120 "$MEHC" build "$DIR/manual_interface_local_lifetimes.meh" --force \
				"--sanitize=$sanitizer" -o "$executable" > "$work/$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			"$timeout" -k 5 30 "$executable" > "$work/$backend-$sanitizer.stdout" 2> "$work/$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
				! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
				printf 'error: %s manual interface local %s output differs or exits %s\n' "$backend" "$sanitizer" "$rc" >&2
				diff -u "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" >&2 || true
				diff -u "$work/expected.stderr" "$work/$backend-$sanitizer.stderr" >&2 || true
				return 1
			fi
		done
		printf 'manual interface local %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_interface_lists() {
	check_marked_output interface_lists
	check_string_memory interface_list_memory
	local work="$TMP/interface-list-rejection" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/unsupported.meh" <<'EOF'
interface UnsupportedSource { fn read() int64 }
class UnsupportedListItem
{
	channels:[]chan[chan[int64]]
	fn read() int64 { ret 1 }
}
fn ignored()
{
	items:[]UnsupportedSource = [new UnsupportedListItem]
}
fn main() { ignored() }
EOF
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/reject-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/unsupported.meh" -o "$work/rejected.o" --force > "$work/rejected.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/rejected.o" ]]; then cat "$work/rejected.log" >&2; return 1; fi
	sed 's/fn main() { ignored() }/fn main() { println("unused interface list") }/' "$work/unsupported.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1
	}
	printf 'interface list check: nested-channel classes compile in interface lists; unused lists do not block compilation\n'
}
check_static_runtime() {
	local work="$TMP/static-runtime" timeout backend label executable rc suffix output
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: static runtime checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	for label in static_runtime interface_multi_results plain_struct_locals plain_struct_lists nested_struct_values struct_field_literals struct_equality pool_blocks interface_lists interface_local_lifetimes interface_argument_lifetimes interface_parent_lifetimes interface_free_fields fallible_constructors any_lifetimes map_read_lifetimes; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$label"
			if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
				"$timeout" 120 "$MEHC" build "$DIR/$label.meh" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
				--static-runtime --static-stdlib -o "$executable" --force > "$work/$backend-$label.build.log" 2>&1; then
				cat "$work/$backend-$label.build.log" >&2; return 1
			fi
			set -- "$executable"
			if [[ "$label" == static_runtime ]]; then set -- "$@" static-argument; fi
			set +e
			"$timeout" 10 "$@" > "$work/$backend-$label.stdout" 2> "$work/$backend-$label.stderr"
			rc=$?
			set -e
			printf '%s\n' "$rc" > "$work/$backend-$label.status"
			[[ "$rc" == 0 ]] || { cat "$work/$backend-$label.stdout" "$work/$backend-$label.stderr" >&2; printf 'error: %s static %s returned %s\n' "$backend" "$label" "$rc" >&2; return 1; }
			/usr/bin/otool -L "$executable" > "$work/$backend-$label.libraries"
			if grep -Eq 'libmeh_(runtime|std)' "$work/$backend-$label.libraries"; then
				cat "$work/$backend-$label.libraries" >&2
				printf 'error: %s static build retains a Meh dylib dependency\n' "$backend" >&2; return 1
			fi
			printf '%s ok\n' "${label//_/ }" > "$work/expected.stdout"
			printf '%s stderr ok\n' "${label//_/ }" > "$work/expected.stderr"
			for suffix in stdout stderr; do
				cmp -s "$work/expected.$suffix" "$work/$backend-$label.$suffix" || {
					cat "$work/$backend-$label.stdout" "$work/$backend-$label.stderr" >&2; return 1;
				}
			done
		done
		for suffix in stdout stderr status; do
			cmp -s "$work/darwin-arm64-$label.$suffix" "$work/llvm-$label.$suffix" || return 1
		done
		printf 'static runtime check: %s matches both backends without Meh dylibs\n' "$label"
	done
	if ! MEH_BACKEND= MEH_CACHE_DIR="$work/darwin-arm64-cache" \
		"$timeout" 120 "$MEHC" build "$DIR/static_runtime.meh" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
		--static-runtime --static-stdlib -o "$work/darwin-arm64-static_runtime" --force -v > "$work/verbose.log" 2>&1; then
		cat "$work/verbose.log" >&2; return 1
	fi
	output="$(cat "$work/verbose.log")"
	[[ "$output" == *llvm-mc* ]] || { cat "$work/verbose.log" >&2; return 1; }
	if printf '%s\n' "$output" | awk '{ for (i=1; i<=NF; i++) { n=split($i, part, "/"); if (part[n] == "opt" || part[n] == "llc") bad=1 } } END { exit !bad }'; then
		cat "$work/verbose.log" >&2
		printf 'error: cached static runtime build invokes opt or llc\n' >&2; return 1
	fi
	printf 'static runtime backend check: cached dependency build uses llvm-mc without opt or llc\n'
}
check_scalar_variant_matches() {
	check_marked_output scalar_variant_matches "$DIR/scalar_variant_matches.meh" yes "" "" "" yes
	check_marked_output variant_match_expressions "$MEH_COMPILER_ROOT/tests/lang/variant_match_expressions.meh" no "" "" "" yes
	check_marked_output variant_payload_bindings "$MEH_COMPILER_ROOT/tests/lang/variant_payload_bindings.meh" no "" "" "" yes
}

check_scalar_variants() {
	check_marked_output scalar_variants "$DIR/scalar_variants.meh" yes "" "" "" yes
	check_marked_output scalar_variant_equality "$DIR/scalar_variant_equality.meh" yes "" "" "" yes
	check_marked_output variant_three_fields "$MEH_COMPILER_ROOT/tests/lang/variant_three_fields.meh" no "" "" "" yes
	check_marked_output variant_equality_subject "$MEH_COMPILER_ROOT/tests/lang/variant_equality_subject.meh" no "" "" "" yes
	check_marked_output variant_zero_defaults "$MEH_COMPILER_ROOT/tests/lang/variant_zero_defaults.meh" no "" "" "" yes
	printf 'scalar variant check: packed construction, copies, calls, maps and active-case equality match\n'
}

check_managed_variant_storage() {
	check_marked_output managed_variant_storage "$DIR/managed_variant_storage.meh" yes "" "" "" yes
}

check_managed_variant_match() {
	check_marked_output managed_variant_match "$DIR/managed_variant_match.meh" yes "" "" "" yes
}

check_manual_variant_match() {
	check_marked_output manual_variant_match "$DIR/manual_variant_match.meh" yes "" "" "" yes
}

check_managed_variant_placements() {
	check_marked_output managed_variant_placements "$DIR/managed_variant_placements.meh" yes "" "" "" yes
}

check_managed_variant_equality() {
	check_marked_output managed_variant_equality "$DIR/managed_variant_equality.meh" yes "" "" "" yes
}

check_manual_struct_equality() {
	check_marked_output manual_struct_equality "$DIR/manual_struct_equality.meh" yes "" "" "" yes
}

check_plain_struct_locals() {
	check_struct_call_results
	check_marked_output plain_struct_locals
	check_string_memory plain_struct_memory
	check_marked_output nested_struct_values
	check_string_memory nested_struct_memory
	check_string_memory nested_struct_zero_values
	check_string_memory struct_field_literals
	check_marked_output struct_equality
	check_string_memory struct_equality_memory
	check_marked_output global_struct_zero "$MEH_COMPILER_ROOT/tests/lang/global_struct_zero.meh" no
	check_string_memory global_struct_copy "$MEH_COMPILER_ROOT/tests/lang/global_struct_copy.meh" no
	check_string_memory global_struct_field_updates "$MEH_COMPILER_ROOT/tests/lang/global_struct_field_updates.meh" no
	check_marked_output global_struct_initialisers "$MEH_COMPILER_ROOT/tests/lang/global_struct_initialisers.meh" no
	check_marked_output imported_struct_global_fields "$DIR/struct_global_fields/main.meh" no
	local work="$TMP/plain-struct-channel-ownership" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	printf 'channel record constructor 1\nchannel record constructor 3\nchannel record constructor 2\nnested channel record globals ok\n' > "$work/expected.stdout"
	check_marked_output channel_record_nested_globals "$DIR/channel_record_nested_globals.meh" no source-runtime "$work/expected.stdout" "" yes
	printf '%s\n' 'struct UnsupportedGlobalRecord { code:chan[int64] }' 'mut unsupported:UnsupportedGlobalRecord = new UnsupportedGlobalRecord' 'fn main() {}' > "$work/unused-global.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-global-cache" \
		"$timeout" -k 5 20 "$MEHC" build "$work/unused-global.meh" -o "$work/unused-global.o" --force > "$work/unused-global.log" 2>&1 || {
		cat "$work/unused-global.log" >&2; return 1;
	}
	printf 'plain struct check: local/nested/global channel records initialise, communicate and clean up on both backends\n'
}
check_struct_call_results() {
	check_string_memory struct_call_results
	check_string_memory struct_method_parameters "$MEH_COMPILER_ROOT/tests/lang/struct_method_parameters.meh" no
	check_string_memory struct_function_parameters "$MEH_COMPILER_ROOT/tests/lang/struct_function_parameters.meh" no
	check_string_memory struct_borrowed_results "$MEH_COMPILER_ROOT/tests/lang/struct_borrowed_results.meh" no
	check_string_memory struct_function_values "$MEH_COMPILER_ROOT/tests/lang/struct_function_values.meh" no
	check_string_memory struct_record_captures "$MEH_COMPILER_ROOT/tests/lang/struct_record_captures.meh" no
	check_string_memory struct_record_pairs "$MEH_COMPILER_ROOT/tests/lang/struct_record_pairs.meh" no
	check_marked_output imported_struct_results "$DIR/struct_result_imports/main.meh" no
	check_string_memory struct_borrowed_tuple_results "$MEH_COMPILER_ROOT/tests/lang/struct_borrowed_tuple_results.meh" no
	check_marked_output channel_record_parameters "$DIR/channel_record_parameters.meh" no source-runtime "" "" yes
	printf 'record parameter check: owned/borrowed values, methods, constructors, interfaces, stack arguments and channel-bearing records match both backends\n'
}
check_plain_struct_lists() {
	check_marked_output plain_struct_lists
	check_string_memory plain_struct_list_memory
	check_marked_output nested_channel_record_lists "$DIR/nested_channel_record_lists.meh" no source-runtime "" "" yes
	printf 'struct list check: nested channel-bearing record elements are copied and cleaned up on both backends\n'
}
check_class_local_lifetimes() {
	check_plain_struct_locals
	check_marked_output class_local_lifetimes
	check_global_class_lifetimes
	check_marked_output class_block_lifetimes
	check_marked_output class_loop_lifetimes
	check_marked_output class_iteration_lifetimes
	check_marked_output unsafe_block_lifetimes
	check_string_memory class_local_memory
	check_string_memory manual_reference_memory
}
check_global_class_lifetimes() {
	check_string_memory global_class_lifetimes "$DIR/global_class_lifetimes.meh" no
	local backend work="$TMP/global-class-nil" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || return 1
	mkdir -p "$work"
	check_verbose_direct "$DIR/global_class_nil.meh" 0 global-class-nil 60
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 10 60 "$MEHC" build "$DIR/global_class_nil.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1 || {
			cat "$work/$backend.log" >&2; return 1;
		}
		set +e
		"$timeout" -k 10 10 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		if [[ "$rc" != 0 || -s "$work/$backend.stdout" || -s "$work/$backend.stderr" ]]; then
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2
			printf 'error: %s nil global class fixture returned %s or wrote unexpected output\n' "$backend" "$rc" >&2
			return 1
		fi
	done
	printf 'global class check: implicit ownership calls resolve runtime without allocations and both backends return zero with empty output\n'
}

check_interface_results() {
	check_marked_output interface_results
	local work="$TMP/any-result-runtime" backend timeout
	timeout="$(command -v timeout || command -v gtimeout)"
	mkdir -p "$work"
	printf 'fn boxed(value:int64) any { ret value }; fn main() int64 { _ = boxed(1); ret 0 }\n' > "$work/main.meh"
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$work/main.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1 || { cat "$work/$backend.log" >&2; return 1; }
		"$timeout" 10 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr" || return 1
		[[ ! -s "$work/$backend.stdout" && ! -s "$work/$backend.stderr" ]] || return 1
	done
	printf 'any result check: boxing-only programs resolve and link their runtime\n'
}
check_captured_closures() {
	check_marked_output captured_closures
	local work="$TMP/minimal-closure" backend rc timeout
	timeout="$(command -v timeout || command -v gtimeout)"
	mkdir -p "$work"
	printf 'fn main() int64 { value = 1; call = fn() int64 { ret value }; ret call() - 1 }\n' > "$work/main.meh"
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$work/main.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1 || { cat "$work/$backend.log" >&2; return 1; }
		set +e
		"$timeout" 10 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		[[ "$rc" == 0 && ! -s "$work/$backend.stdout" && ! -s "$work/$backend.stderr" ]] || return 1
	done
	check_marked_output channel_record_pairs "$DIR/channel_record_pairs.meh" no source-runtime "" "" yes
	printf 'minimal closure check: capture-only programs resolve and link the runtime; channel-record pair callbacks transfer and clean up values\n'
}

check_main_return_status() {
	gtimeout -k 10 900 sh "$MEH_COMPILER_ROOT/tests/toolchain/darwin_arm64_main_return_status_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
}

check_void_main() {
	local label fixture backend executable rc suffix marker timeout work="$TMP/void-main"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: void main checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'fn main() {}\n' > "$work/empty.meh"
	for label in empty void_main void_main_args; do
		: > "$work/expected.stdout"
		: > "$work/expected.stderr"
		fixture="$work/empty.meh"
		if [[ "$label" != empty ]]; then
			fixture="$DIR/$label.meh"
			marker="${label//_/ }"
			printf '%s body\n%s ok\n' "$marker" "$marker" > "$work/expected.stdout"
			printf '%s stderr ok\n' "$marker" > "$work/expected.stderr"
		fi
		for backend in darwin-arm64 llvm; do
			executable="$work/$label-$backend"
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$label-$backend-cache" \
				"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$executable.log" 2>&1 || {
				cat "$executable.log" >&2; return 1;
			}
			set +e
			if [[ "$label" == void_main_args ]]; then
				"$timeout" 10 "$executable" startup > "$executable.stdout" 2> "$executable.stderr"
			else
				"$timeout" 10 "$executable" > "$executable.stdout" 2> "$executable.stderr"
			fi
			rc=$?
			set -e
			printf '%s\n' "$rc" > "$executable.status"
			[[ "$rc" == 0 ]] || { cat "$executable.stdout" "$executable.stderr" >&2; return 1; }
			for suffix in stdout stderr; do
				cmp -s "$work/expected.$suffix" "$executable.$suffix" || {
					cat "$executable.stdout" "$executable.stderr" >&2; return 1;
				}
			done
		done
		for suffix in stdout stderr status; do
			cmp -s "$work/$label-darwin-arm64.$suffix" "$work/$label-llvm.$suffix" || return 1
		done
	done
	printf 'void main check: empty bodies, fallthrough, explicit return, deferred cleanup and startup arguments match LLVM\n'
}

check_c_extern_arguments() {
	check_string_memory c_extern_arguments "$DIR/c_extern_arguments/main.meh" yes source-runtime
	check_verbose_direct "$DIR/c_extern_arguments/main.meh" 0 c-extern-arguments 60
}
check_c_extern_full_runtime() {
	local label="$1" fixture="$2" stdout_marker="$3" stderr_marker="$4"
	local work="$TMP/$label-full-runtime" timeout backend executable rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: %s full-runtime check requires timeout or gtimeout\n' "$label" >&2; return 1; }
	mkdir -p "$work"
	printf '%s\n' "$stdout_marker" > "$work/expected.stdout"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 5 90 "$MEHC" build "$fixture" -o "$executable" --runtime full \
			--stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib --force > "$work/$backend.build.log" 2>&1 || {
			cat "$work/$backend.build.log" >&2; return 1;
		}
		set +e
		MEH_LEAK=1 MEH_MEMORY_STATS=1 "$timeout" -k 2 10 "$executable" > "$work/$backend.full.stdout" 2> "$work/$backend.full.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.full.status"
		if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend.full.stdout" ||
			! grep -Fxq "$stderr_marker" "$work/$backend.full.stderr" ||
			! grep -Fxq 'meh leak report: 0 object(s) never freed (0 bytes total)' "$work/$backend.full.stderr" ||
			! grep -Eq '^meh memory stats: raw_allocs=[0-9]+ raw_frees=[0-9]+ reuse_hits=[0-9]+ chunk_maps=[0-9]+ direct_maps=[0-9]+ direct_unmaps=[0-9]+ lock_acquires=[0-9]+ lock_retries=[0-9]+ retains=[0-9]+ releases=[0-9]+ destroys=[0-9]+$' "$work/$backend.full.stderr"; then
			cat "$work/$backend.full.stdout" "$work/$backend.full.stderr" >&2
			printf 'error: %s %s full-runtime check failed\n' "$backend" "$label" >&2; return 1
		fi
		set +e
		MEH_MEMORY_STATS=1 "$timeout" -k 2 10 "$executable" > "$work/$backend.stats.stdout" 2> "$work/$backend.stats.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.stats.status"
		if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend.stats.stdout" ||
			! grep -Fxq "$stderr_marker" "$work/$backend.stats.stderr" ||
			grep -Fq 'meh leak report:' "$work/$backend.stats.stderr" ||
			! grep -Eq '^meh memory stats: raw_allocs=[0-9]+ raw_frees=[0-9]+ reuse_hits=[0-9]+ chunk_maps=[0-9]+ direct_maps=[0-9]+ direct_unmaps=[0-9]+ lock_acquires=[0-9]+ lock_retries=[0-9]+ retains=[0-9]+ releases=[0-9]+ destroys=[0-9]+$' "$work/$backend.stats.stderr"; then
			cat "$work/$backend.stats.stdout" "$work/$backend.stats.stderr" >&2
			printf 'error: %s %s stats-only check failed\n' "$backend" "$label" >&2; return 1
		fi
	done
	printf '%s full-runtime check: zero-leak shutdown and stats-only shutdown pass both backends\n' "$label"
}
check_c_extern_records() {
	local work="$TMP/c-extern-records" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: C extern record checks require timeout or gtimeout\n' >&2; return 1; }
	check_marked_output C_extern_records "$DIR/c_extern_records/main.meh" yes source-runtime
	mkdir -p "$work"
	cat > "$work/unsupported.meh" <<'EOF'
union UnsupportedValue { integer:int64; fraction:float64 }
struct UnsupportedRecord { value:UnsupportedValue }
extern fn unsupportedCRecord(value:UnsupportedRecord) int64
fn main() int64 { ret unsupportedCRecord(new UnsupportedRecord) }
EOF
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" -k 5 20 "$MEHC" build "$work/unsupported.meh" --runtime full \
		--static-runtime --static-stdlib -o "$work/unsupported.o" --force \
		> "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
		! grep -Fq "C arguments only for 'unsupportedCRecord'" "$work/unsupported.log" ||
		! grep -Fq "$work/unsupported.meh:4" "$work/unsupported.log"; then
		cat "$work/unsupported.log" >&2; return 1
	fi
	cat > "$work/unused.meh" <<'EOF'
struct FloatRecord { value:float64 }
struct MixedRecord { integer:int64; fraction:float64 }
struct BoolRecord { flag:bool; integer:int64 }
struct InnerRecord { value:int64 }
struct NestedRecord { inner:InnerRecord }
struct LargeFloatRecord { a:float64; b:float64; c:float64; d:float64; e:float64 }
union UnsupportedValue { integer:int64; fraction:float64 }
struct UnsupportedRecord { value:UnsupportedValue }
extern fn unusedFloatHfa(value:FloatRecord) int64
extern fn unusedMixedRecord(value:MixedRecord) int64
extern fn unusedBoolRecord(value:BoolRecord) int64
extern fn unusedNestedRecord(value:NestedRecord) int64
extern fn unusedLargeFloatRecord(value:LargeFloatRecord) int64
extern fn unusedUnsupported(value:UnsupportedRecord) UnsupportedRecord
fn main() int64 { ret 0 }
EOF
	MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$work/unused.meh" --runtime full \
		--static-runtime --static-stdlib -o "$work/unused" --force \
		> "$work/unused-build.log" 2>&1 || { cat "$work/unused-build.log" >&2; return 1; }
	"$timeout" -k 2 10 "$work/unused" > "$work/unused.stdout" 2> "$work/unused.stderr" || return 1
	[[ ! -s "$work/unused.stdout" && ! -s "$work/unused.stderr" ]] || return 1
	printf 'C extern record check: channel-handle arguments/results and nested channels match both backends; unused unsupported declarations are ignored\n'
}
