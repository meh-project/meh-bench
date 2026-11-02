check_map_lengths() {
	local fixture="$DIR/map_lengths.meh" backend executable rc work="$TMP/map-lengths" timeout suffix form expression
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: map-length checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'map lengths ok\n' > "$work/expected.stdout"
	printf 'map lengths stderr ok\n' > "$work/expected.stderr"
	printf 'runtime: nil dereference (map)\n' > "$work/expected.nil-diagnostic"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s map-length fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s map-length %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
		for form in builtin method; do
			expression='len(values)'
			if [[ "$form" == method ]]; then expression='values.len()'; fi
			printf 'fn main() int64 { values:map[string]string; %s; ret 0 }\n' "$expression" > "$work/nil-$form.meh"
			if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-nil-$form-cache" \
				"$timeout" 60 "$MEHC" build "$work/nil-$form.meh" -o "$work/$backend-nil-$form" --force > "$work/$backend-nil-$form.build.log" 2>&1; then
				cat "$work/$backend-nil-$form.build.log" >&2; return 1
			fi
			set +e
			("$timeout" 10 "$work/$backend-nil-$form" > "$work/$backend-nil-$form.stdout" 2> "$work/$backend-nil-$form.stderr") 2>/dev/null
			rc=$?
			set -e
			printf '%s\n' "$rc" > "$work/$backend-nil-$form.status"
			head -n 1 "$work/$backend-nil-$form.stderr" > "$work/$backend-nil-$form.diagnostic"
			if [[ "$rc" != 134 || -s "$work/$backend-nil-$form.stdout" ]] ||
				! cmp -s "$work/expected.nil-diagnostic" "$work/$backend-nil-$form.diagnostic"; then
				printf 'error: %s nil map %s length failed without the expected abort and diagnostic\n' "$backend" "$form" >&2
				cat "$work/$backend-nil-$form.stderr" >&2; return 1
			fi
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for map lengths (%s)\n' "$suffix" >&2; return 1;
		}
	done
	for form in builtin method; do
		for suffix in stdout status diagnostic; do
			cmp -s "$work/darwin-arm64-nil-$form.$suffix" "$work/llvm-nil-$form.$suffix" || {
				printf 'error: direct and LLVM differ for nil map %s length (%s)\n' "$form" "$suffix" >&2; return 1;
			}
		done
	done
	printf 'map-length check: both length forms, empty maps, growth, overwrites, aliases, nested calls and nil-map abort diagnostics match both backends\n'
}

check_empty_map_probes() {
	check_marked_output empty_map_probes "$DIR/empty_map_probes.meh" yes "" "" "" yes
}

check_map_delete() {
	check_string_memory map_tombstones "$DIR/map_tombstones.meh" no source-runtime
	local fixture="$DIR/map_delete.meh" backend executable rc work="$TMP/map-delete" timeout suffix form expression
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: map deletion checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'map deletion ok\n' > "$work/expected.stdout"
	printf 'map deletion stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s map deletion fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s map deletion %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for map deletion (%s)\n' "$suffix" >&2; return 1;
		}
	done
	for form in builtin method; do
		expression='delete(values, "absent")'
		if [[ "$form" == method ]]; then expression='values.delete("absent")'; fi
		mkdir -p "$work/link-$form"
		printf 'fn main() int64 { values:map[string]int64; %s; ret 0 }\n' "$expression" > "$work/link-$form/main.meh"
		if ! MEH_BACKEND= MEH_CACHE_DIR="$work/link-$form-cache" \
			"$timeout" 60 "$MEHC" build "$work/link-$form/main.meh" -o "$work/link-$form/app" --force > "$work/link-$form/build.log" 2>&1; then
			cat "$work/link-$form/build.log" >&2; return 1
		fi
		expression='delete(values, key)'
		if [[ "$form" == method ]]; then expression='values.delete(key)'; fi
		mkdir -p "$work/error-$form"
		printf 'fn main()\n{\n\tvalues = new(map[error]int64)\n\tkey = error("key")\n\tvalues[key] = 7\n\t%s\n\tif len(values) != 0 { exit(1) }\n\tprintln("error map deletion ok")\n}\n' "$expression" > "$work/error-$form/main.meh"
		printf 'error map deletion ok\n' > "$work/error-$form/expected"
		for backend in darwin-arm64 llvm; do
			if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$TMP/source-runtime-$backend-cache" \
				"$timeout" -k 5 60 "$MEHC" build "$work/error-$form/main.meh" -o "$work/error-$form/$backend" \
				--stdlib "$MEH_COMPILER_ROOT/stdlib" --static-runtime --static-stdlib --force > "$work/error-$form/$backend.log" 2>&1; then
				cat "$work/error-$form/$backend.log" >&2; return 1
			fi
			if ! "$timeout" -k 2 10 "$work/error-$form/$backend" > "$work/error-$form/$backend.stdout" 2> "$work/error-$form/$backend.stderr" ||
				! cmp -s "$work/error-$form/expected" "$work/error-$form/$backend.stdout" || [[ -s "$work/error-$form/$backend.stderr" ]]; then
				cat "$work/error-$form/$backend.stdout" "$work/error-$form/$backend.stderr" >&2; return 1
			fi
		done
	done
	printf 'map deletion check: both forms, missing keys, tombstone reuse, aliases, nested calls, loops and supported key types including error keys match both backends\n'
}

check_map_list_append() {
	local fixture="$DIR/map_list_append.meh" backend executable rc work="$TMP/map-list-append" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: map-list append checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'map list append ok\n' > "$work/expected.stdout"
	printf 'map list append stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s map-list append fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s map-list append %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for map-list append (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn unsupported(values:map[string][]chan[chan[int64]]) {\n\tchannel = new(chan[chan[int64]], 1); append(values["x"], channel)\n}\nfn main() int64 { unsupported(new(map[string][]chan[chan[int64]])); ret 0 }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	sed 's/^fn main().*/fn main() int64 { ret 0 }/' "$work/unsupported.meh" > "$work/unused.meh"
	if ! MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$work/unused.meh" -o "$work/unused" --force > "$work/unused.log" 2>&1; then
		cat "$work/unused.log" >&2; return 1
	fi
	printf 'map-list append check: string, integer and boolean keys, growth, shared objects, nested arguments, map entry replacement and byte lists match both backends\n'
}

check_buffers() {
	local fixture="$DIR/buffers.meh" backend executable rc work="$TMP/buffers" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: buffer checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'buffers ok\n' > "$work/expected.stdout"
	printf 'buffers stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s buffer fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s buffer %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for buffers (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn main() int64 { b:buffer; b.reset(); free(b); ret 0 }\n' > "$work/minimal.meh"
	if ! MEH_BACKEND= MEH_CACHE_DIR="$work/minimal-cache" \
		"$timeout" 60 "$MEHC" build "$work/minimal.meh" -o "$work/minimal" --force > "$work/minimal.log" 2>&1; then
		cat "$work/minimal.log" >&2; return 1
	fi
	"$timeout" 10 "$work/minimal" > "$work/minimal.stdout" 2> "$work/minimal.stderr"
	[[ ! -s "$work/minimal.stdout" && ! -s "$work/minimal.stderr" ]] || { printf 'error: minimal buffer program emitted unexpected output\n' >&2; return 1; }
	printf 'fn unsupported() {\n\tb = new buffer\n\tb.appendByte(1.5)\n}\nfn main() int64 { unsupported(); ret 0 }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
		! grep -Fq "buffer method 'appendByte' has an unsupported argument type" "$work/unsupported.log" ||
		! grep -Fq "$work/unsupported.meh:3" "$work/unsupported.log"; then
		printf 'error: floating buffer argument failed without a prompt source-labelled diagnostic\n' >&2
		cat "$work/unsupported.log" >&2; return 1
	fi
	sed 's/unsupported(); ret 0/ret 0/' "$work/unsupported.meh" > "$work/unused.meh"
	if ! MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 60 "$MEHC" build "$work/unused.meh" -o "$work/unused" --force > "$work/unused.log" 2>&1; then
		cat "$work/unused.log" >&2; return 1
	fi
	printf 'buffer check: construction, append, growth, reset, freeze, reuse, fields, nested arguments and free match both backends; unsupported reachable arguments are diagnosed\n'
}

check_raw_wrap() {
	local fixture="$DIR/raw_wrap.meh" backend executable rc work="$TMP/raw-wrap" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: rawWrap checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'raw wrap ok\n' > "$work/expected.stdout"
	printf 'raw wrap stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s rawWrap fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s rawWrap %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for rawWrap (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'interface Value { fn read() int64 }\n@unsafe\nfn wrapped(address:uint64) Value { ret rawWrap(address) }\nfn main() int64 { value = wrapped(uint64(0)); ret 0 }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
		! grep -Fq 'Darwin/arm64 direct backend' "$work/unsupported.log"; then
		printf 'error: interface rawWrap failed without a prompt direct-backend diagnostic\n' >&2
		cat "$work/unsupported.log" >&2; return 1
	fi
	printf 'rawWrap check: typed string, class, list and error pointers, nil, grouped and multi-result returns match both backends; interface wrapping is rejected\n'
}

check_ownership_type_graph() {
	local work="$TMP/ownership-type-graph" i
	mkdir -p "$work"
	{
		for ((i = 0; i < 24; i++)); do
			printf 'class ProbeNode%d { next:ProbeNode%d; children:[]ProbeNode%d; index:map[int64]ProbeNode%d; observer:weak ProbeNode%d; value:int64 }\n' \
				"$i" "$(((i + 1) % 24))" "$(((i + 2) % 24))" "$(((i + 3) % 24))" "$(((i + 4) % 24))"
		done
		for ((i = 0; i < 96; i++)); do
			printf 'fn inspect%d(node:ProbeNode%d) int64 { if node != nil { ret node.value }; ret 0 }\n' "$i" "$((i % 24))"
		done
		printf 'fn main() {\nroot = new ProbeNode0\nroot.value = 17\ntotal = inspect0(root)\n'
		for ((i = 0; i < 96; i++)); do printf 'total += inspect%d(nil)\n' "$i"; done
		printf 'if total != 17 { exit(1) }\nprintln("ownership graph ok")\n}\n'
	} > "$work/main.meh"
	check_marked_output ownership_graph "$work/main.meh" no
}

check_destructor_reachability() {
	check_string_memory destructor_reachability "$DIR/destructor_reachability.meh" no
	check_verbose_direct "$DIR/destructor_reachability.meh" 0 destructor-reachability 60
}

check_reachability_passes() {
	check_string_memory reachability_passes "$DIR/reachability_passes.meh" no
	check_verbose_direct "$DIR/reachability_passes.meh" 0 reachability-passes 60
}

check_weak_record_literals() {
	check_string_memory weak_record_literals "$DIR/weak_record_literals.meh" no
	check_verbose_direct "$DIR/weak_record_literals.meh" 0 weak-record-literals 60
}

check_weak_record_copies() {
	check_string_memory weak_record_copies "$DIR/weak_record_copies.meh" no
	check_string_memory unused_weak_targets "$DIR/unused_weak_targets.meh" no
	check_verbose_direct "$DIR/weak_record_copies.meh" 0 weak-record-copies 60
	check_marked_output weak_target_reachability "$DIR/weak_target_reachability.meh" no source-runtime "" "" yes
	check_verbose_direct "$DIR/weak_target_reachability.meh" 0 weak-target-reachability 60
	printf 'weak target check: fresh and retained targets run reachable destructors and clear weak references\n'
}

check_gooey_regressions() {
	check_marked_output float_field_assignment "$MEH_COMPILER_ROOT/tests/lang/float_field_assignment.meh" no
	check_string_memory deinit_method_call "$MEH_COMPILER_ROOT/tests/lang/deinit_method_call.meh" no
	check_string_memory deinit_methods "$MEH_COMPILER_ROOT/tests/memory/deinit_methods.meh" no
	check_string_memory weak_class_fields "$DIR/weak_class_fields.meh" no
	check_verbose_direct "$MEH_COMPILER_ROOT/tests/lang/deinit_method_call.meh" 0 deinit-method-call 60
}

check_float_unsigned_constants() {
	check_string_memory float_unsigned_constants "$DIR/float_unsigned_constants.meh" no
	check_verbose_direct "$DIR/float_unsigned_constants.meh" 0 float-unsigned-constants 60
}

check_class_global_initialisers() {
	check_string_memory class_global_initialisers "$DIR/class_global_initialisers.meh" no
	check_verbose_direct "$DIR/class_global_initialisers.meh" 0 class-global-initialisers 60
	local work="$TMP/class-global-channel" timeout backend rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/main.meh" <<'MEH'
struct InitialisedChannelField { value:chan[int64] }
class InitialisedChannelGlobal {
	field:InitialisedChannelField
	fn init() { self.field = new InitialisedChannelField{value:new(chan[int64], 1)} }
	fn deinit() { free(self.field.value) }
}
mut ChannelGlobal:InitialisedChannelGlobal = new InitialisedChannelGlobal
fn main() {
	ChannelGlobal.field.value.send(73)
	if ChannelGlobal.field.value.recv() != 73 { exit(1) }
	println("class global channel initialiser ok")
}
MEH
	printf 'class global channel initialiser ok\n' > "$work/expected.stdout"
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 10 60 "$MEHC" build "$work/main.meh" -o "$work/$backend" --force --runtime full \
			--stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib > "$work/$backend.build.log" 2>&1 || {
			cat "$work/$backend.build.log" >&2; return 1;
		}
		set +e
		MEH_LEAK=1 "$timeout" -k 5 10 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		if (( rc != 0 )) || ! cmp -s "$work/expected.stdout" "$work/$backend.stdout" || \
			! cmp -s "$work/expected.stderr" "$work/$backend.stderr"; then
			printf 'error: %s class global channel initialiser failed (status %s)\n' "$backend" "$rc" >&2
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; return 1
		fi
	done
	printf 'class global check: channel fields initialise, communicate and deinitialise on both backends\n'
}

check_float_local_widening() {
	check_string_memory float_local_widening "$DIR/float_local_widening.meh" no
	check_verbose_direct "$DIR/float_local_widening.meh" 0 float-local-widening 60
}

check_float_argument_widening() {
	check_string_memory float_argument_widening "$DIR/float_argument_widening.meh" no
	check_verbose_direct "$DIR/float_argument_widening.meh" 0 float-argument-widening 60
}

check_float_return_widening() {
	check_string_memory float_return_widening "$DIR/float_return_widening.meh" no source-runtime
	check_verbose_direct "$DIR/float_return_widening.meh" 0 float-return-widening 60
	local work="$TMP/float-return-rejection" backend rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	printf 'fn narrow(value:float64) float32 { ret value }\nfn main() { narrow(1.25) }\n' > "$work/narrow.meh"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 10 60 "$MEHC" build "$work/narrow.meh" -o "$work/$backend.o" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		if (( rc == 0 || rc == 124 || rc == 137 )) || [[ -e "$work/$backend.o" ]] ||
			! grep -Fq 'return value 1 must be float32, got float64' "$work/$backend.log" ||
			! grep -Fq "$work/narrow.meh:1" "$work/$backend.log"; then
			cat "$work/$backend.log" >&2; return 1
		fi
	done
	printf 'float return check: implicit narrowing of typed float64 values retains shared source diagnostics\n'
}

check_float_list_widening() {
	check_string_memory float_list_widening "$DIR/float_list_widening.meh" no
	check_verbose_direct "$DIR/float_list_widening.meh" 0 float-list-widening 60
}

check_float32_maps() {
	check_string_memory float32_maps "$DIR/float32_maps.meh" no source-runtime
	check_verbose_direct "$DIR/float32_maps.meh" 0 float32-maps 60
}
check_float_map_format() {
	check_string_memory float_map_format "$DIR/float_map_format.meh" no source-runtime
	check_verbose_direct "$DIR/float_map_format.meh" 0 float-map-format 60
}

check_float_map_widening() {
	check_string_memory float_map_widening "$DIR/float_map_widening.meh" no
	check_verbose_direct "$DIR/float_map_widening.meh" 0 float-map-widening 60
}

check_float32_sets() {
	check_string_memory float32_sets "$DIR/float32_sets.meh" no source-runtime
	check_verbose_direct "$DIR/float32_sets.meh" 0 float32-sets 60
}

check_float_set_widening() {
	check_string_memory float_set_widening "$DIR/float_set_widening.meh" no
	check_verbose_direct "$DIR/float_set_widening.meh" 0 float-set-widening 60
}

check_constant_branches() {
	# Reuse the semantic build for the verbose pipeline assertion.
	MEH_TEST_VERBOSE_DIRECT=yes check_string_memory constant_branches "$DIR/constant_branches/main.meh" no
	if ! verbose_direct_programme_tools "$TMP/constant_branches/darwin-arm64.log"; then
		cat "$TMP/constant_branches/darwin-arm64.log" >&2
		printf 'error: direct constant-branches programme must use llvm-mc; opt/llc are allowed only within completed static-runtime builds\n' >&2
		return 1
	fi
	printf 'backend check: verbose direct constant-branches programme uses llvm-mc; static-runtime commands checked separately\n'
}

check_discarded_receives() {
	check_string_memory discarded_receives "$DIR/discarded_receives.meh" no
	check_verbose_direct "$DIR/discarded_receives.meh" 0 discarded-receives 60
}

check_float32_scalars() {
	check_string_memory float32_scalars "$DIR/float32_scalars.meh" no
	check_string_memory float_field_assignments "$MEH_COMPILER_ROOT/tests/lang/float_field_assign.meh" no
	check_verbose_direct "$DIR/float32_scalars.meh" 0 float32-scalars 60
}

check_float32_calls() {
	check_marked_output float32_imports "$DIR/float32_imports/main.meh" no
	check_string_memory float32_calls "$DIR/float32_calls.meh" no
	check_verbose_direct "$DIR/float32_calls.meh" 0 float32-calls 60
}

check_timed_wait_progress() {
	MEHPROCS=1 check_string_memory timed_wait_progress "$DIR/timed_wait_progress.meh" no source-runtime
	MEHPROCS=10 check_built_memory timed_wait_progress
	check_verbose_direct "$DIR/timed_wait_progress.meh" 0 timed-wait-progress 60
}

check_monotonic_clock() {
	MEHPROCS=1 check_string_memory monotonic_clock "$DIR/monotonic_clock.meh" no source-runtime
	MEHPROCS=10 check_built_memory monotonic_clock
	check_verbose_direct "$DIR/monotonic_clock.meh" 0 monotonic-clock 60
}

check_nil_select() {
	MEHPROCS=1 check_string_memory nil_select "$DIR/nil_select.meh" no source-runtime
	MEHPROCS=10 check_built_memory nil_select
	check_verbose_direct "$DIR/nil_select.meh" 0 nil-select 60
}

check_coroutine_cancellation() {
	check_string_memory coroutine_cancellation "$DIR/coroutine_cancellation.meh" no
	check_verbose_direct "$DIR/coroutine_cancellation.meh" 0 coroutine-cancellation 60
}

check_select_channels() {
	check_string_memory select_channels "$DIR/select_channels.meh" no
	check_verbose_direct "$DIR/select_channels.meh" 0 select-channels 60
	check_marked_output select_channel_records "$DIR/select_channel_records.meh" no source-runtime "" "" yes
	printf 'select check: channel-bearing record payloads match direct and LLVM and release nested handles once\n'
}

check_float_channel_widening() {
	check_string_memory float_channel_widening "$DIR/float_channel_widening.meh" no
	check_verbose_direct "$DIR/float_channel_widening.meh" 0 float-channel-widening 60
}

check_float32_channels() {
	MEHPROCS=1 check_string_memory float32_channels "$DIR/float32_channels.meh" no source-runtime
	MEHPROCS=10 check_built_memory float32_channels
	check_verbose_direct "$DIR/float32_channels.meh" 0 float32-channels 60
}

check_float32_lists() {
	check_string_memory float32_lists "$DIR/float32_lists.meh" no source-runtime
	check_verbose_direct "$DIR/float32_lists.meh" 0 float32-lists 60
}

check_float32_format() {
	check_string_memory float32_format "$DIR/float32_format.meh" no
	check_verbose_direct "$DIR/float32_format.meh" 0 float32-format 60
}

check_float32_globals() {
	check_string_memory float32_globals "$DIR/float32_globals/main.meh" no
	check_verbose_direct "$DIR/float32_globals/main.meh" 0 float32-globals 60
}

check_float_globals() {
	check_string_memory float_globals "$DIR/float_globals/main.meh" no
	check_marked_output float_global_startup "$DIR/float_global_startup.meh" no
	check_verbose_direct "$DIR/float_globals/main.meh" 0 float-globals 60
}

check_manual_string_globals() {
	check_marked_output manual_string_globals "$DIR/manual_string_globals.meh" yes "" "" "" yes
	check_marked_output manual_global_alias_ownership "$DIR/manual_global_alias_ownership.meh" yes "" "" "" yes
}

check_string_globals() {
	check_string_memory global_string_lifetimes "$DIR/global_string_lifetimes.meh" no
	local fixture="$DIR/string_globals/main.meh" backend executable rc work="$TMP/string_globals" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: string global checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'string globals ok\n' > "$work/expected.stdout"
	printf 'string globals stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s string global fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s string global %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for string_globals (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'mut Word:string = "start"\nfn main() int64 { Word += "end"; ret 0 }\n' > "$work/minimal.meh"
	if ! MEH_BACKEND= MEH_CACHE_DIR="$work/minimal-cache" \
		"$timeout" 60 "$MEHC" build "$work/minimal.meh" -o "$work/minimal" --force > "$work/minimal.log" 2>&1; then
		cat "$work/minimal.log" >&2; return 1
	fi
	"$timeout" 10 "$work/minimal" > "$work/minimal.stdout" 2> "$work/minimal.stderr"
	[[ ! -s "$work/minimal.stdout" && ! -s "$work/minimal.stderr" ]] || { printf 'error: minimal string-global concatenation emitted unexpected output\n' >&2; return 1; }
	printf 'mut unsupported:[]chan[chan[int64]]\nfn main() int64 {\n\tunsupported = nil\n\tret 0\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	printf 'string global check: static strings, imported reads and writes, nil/empty strings, shared updates, nested compound arguments and shadowing match both backends\n'
}

check_checksums() {
	local fixture="$DIR/checksums.meh" backend executable rc work="$TMP/checksums" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: checksum checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'checksums ok\n' > "$work/expected.stdout"
	printf 'checksums stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s checksum fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s checksum %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for checksums (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'checksum check: standard vectors, custom polynomials, word and byte updates, nested arguments match both backends\n'
}

check_discarded_calls() {
	local fixture="$DIR/discarded_calls.meh" backend executable rc work="$TMP/discarded-calls" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: discarded call checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'discarded calls ok\n' > "$work/expected.stdout"
	printf 'discarded calls stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s discarded call fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s discarded call %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for discarded-calls (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'interface Unsupported { fn read() int64, int64, int64 }\nfn main() int64 {\n\tsource:Unsupported = nil\n\tsource.read()\n\tret 0\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
		! grep -Fq "method 'read' returns 3 values; assign them together" "$work/unsupported.log" ||
		! grep -Fq "$work/unsupported.meh:4" "$work/unsupported.log"; then
		printf 'error: unsupported discarded interface call failed without a prompt source-labelled diagnostic\n' >&2
		cat "$work/unsupported.log" >&2; return 1
	fi
	printf 'discarded call check: direct, class, interface and deferred calls, indirect result storage and floating-point argument registers match both backends; unsupported results are diagnosed\n'
}

check_map_lookup_results() {
	local fixture="$DIR/map_lookup_results.meh" backend executable rc work="$TMP/map-lookup-results" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: map lookup checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'map lookup results ok\n' > "$work/expected.stdout"
	printf 'map lookup results stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s map lookup fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s map lookup %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for map-lookup-results (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'class Unsupported {}\nextend class Unsupported\n{\n\tfn read() int64\n\t{\n\t\tunsupported:[]chan[chan[int64]] = nil\n\t\tret 0\n\t}\n}\nfn main() int64 { box = new Unsupported; ret box.read() }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	printf 'map lookup check: values, presence, discarded results, nested calls, fields and loop locals match both backends; method source paths are preserved\n'
}

check_map_iteration() {
	local fixture="$DIR/map_iteration.meh" backend executable rc work="$TMP/map-iteration" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: map iteration checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'map iteration ok\n' > "$work/expected.stdout"
	printf 'map iteration stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s map iteration fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s map iteration %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for map-iteration (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn main() int64 {\n\tvalues:map[int64]chan[[]chan[chan[int64]]]\n\tfor key, value = values { break }\n\tret 0\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	sed 's/fn main()/fn ignored()/' "$work/unsupported.meh" > "$work/unused.meh"
	printf '\nfn main() { println("unused unsupported map iteration") }\n' >> "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 60 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	printf 'map iteration check: nested loops, scoped names, discarded entries, fields, empty maps and once-only evaluation match both backends; nested channel entries compile\n'
}

check_interface_multi_results() {
	check_string_memory interface_float_results "$DIR/interface_float_results.meh" no
	check_string_memory interface_float_arguments "$DIR/interface_float_arguments.meh" no
	check_string_memory interface_result_tuples "$DIR/interface_result_tuples.meh" no
	check_string_memory interface_tuple_results "$DIR/interface_tuple_results.meh" no
	check_string_memory interface_result_buffers "$DIR/interface_result_buffers.meh" no
	check_string_memory interface_stack_arguments "$DIR/interface_stack_arguments.meh" no
	check_string_memory interface_pair_arguments "$DIR/interface_pair_arguments.meh" no
	local fixture="$DIR/interface_multi_results.meh" backend executable rc work="$TMP/interface-multi-results" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: interface multi-result checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'interface multi results ok\n' > "$work/expected.stdout"
	printf 'interface multi results stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s interface multi-result fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s interface multi-result %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for interface multi results (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf '6\n' > "$work/three-results.stdout"
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/three-results.stderr"
	for backend in darwin-arm64 llvm; do
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/three-results-$backend-cache" \
			"$timeout" -k 5 60 "$MEHC" build "$DIR/interface_unsupported_multi_results.meh" \
			--runtime full --static-runtime --static-stdlib --force -o "$work/three-results-$backend" \
			> "$work/three-results-$backend.build.log" 2>&1; then
			cat "$work/three-results-$backend.build.log" >&2; return 1
		fi
		set +e
		MEH_LEAK=1 "$timeout" -k 5 10 "$work/three-results-$backend" \
			> "$work/three-results-$backend.stdout" 2> "$work/three-results-$backend.stderr"
		rc=$?
		set -e
		[[ "$rc" == 0 ]] && cmp -s "$work/three-results.stdout" "$work/three-results-$backend.stdout" &&
			cmp -s "$work/three-results.stderr" "$work/three-results-$backend.stderr" || {
				printf 'error: %s three-result interface call returned %s or leaked\n' "$backend" "$rc" >&2
				cat "$work/three-results-$backend.stdout" "$work/three-results-$backend.stderr" >&2
				return 1
			}
	done
	check_marked_output interface_channel_record_pairs "$DIR/interface_channel_record_pairs.meh" no source-runtime "" "" yes
	printf 'interface multi-result check: local and field receivers, errors, nested arguments, loops, and channel-bearing record/mixed results match both backends\n'
}

check_recursion() {
	local fixture="$DIR/recursion.meh" backend backend_lower executable rc
	printf 'recursive calls ok\n' > "$TMP/recursion.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/recursion-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/recursion-direct-cache" "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/recursion-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/recursion-$backend_lower.stdout" 2> "$TMP/recursion-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/recursion-$backend_lower.status"
		[[ "$rc" == 0 && ! -s "$TMP/recursion-$backend_lower.stderr" ]] || { printf 'error: %s recursion fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/recursion-direct.$suffix" "$TMP/recursion-llvm.$suffix" || { printf 'error: direct and LLVM differ for recursion (%s)\n' "$suffix" >&2; return 1; }
	done
	cmp -s "$TMP/recursion.expected" "$TMP/recursion-direct.stdout" || { printf 'error: recursion output differs from expected bytes\n' >&2; return 1; }
	printf 'recursion check: direct and LLVM match recursive calls\n'
}

check_local_lists() {
	check_marked_output narrow_negative_lists "$MEH_COMPILER_ROOT/tests/lang/narrow_negative_lists.meh" no
	check_negative_list_ranges
	local fixture="$DIR/local_lists.meh" bounds="$DIR/list_bounds.meh" backend backend_lower executable rc work bounds_case
	printf 'local scalar lists ok\n' > "$TMP/local-lists.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/local-lists-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/local-lists-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/local-lists-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/local-lists-$backend_lower.stdout" 2> "$TMP/local-lists-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/local-lists-$backend_lower.status"
		cmp -s "$TMP/local-lists.expected" "$TMP/local-lists-$backend_lower.stdout" || {
			printf 'error: %s local-list stdout differs from expected bytes\n' "$backend" >&2; return 1;
		}
		[[ ! -s "$TMP/local-lists-$backend_lower.stderr" ]] || { printf 'error: %s wrote unexpected local-list diagnostics\n' "$backend" >&2; return 1; }
		[[ "$rc" == 0 ]] || { printf 'error: %s local-list fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for bounds_case in high negative; do
			bounds="$DIR/list_bounds.meh"
			if [[ "$bounds_case" == negative ]]; then bounds="$DIR/list_bounds_negative.meh"; fi
			work="$TMP/local-list-bounds-$bounds_case-$backend_lower"
			if [[ "$backend" == direct ]]; then
				MEH_BACKEND= MEH_CACHE_DIR="$TMP/local-list-bounds-$bounds_case-direct-cache" \
					"$MEHC" build "$bounds" -o "$work" --force
			else
				MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/local-list-bounds-$bounds_case-llvm-cache" "$MEHC" build "$bounds" -o "$work" --force
			fi
			set +e; ( "$work" > "$TMP/local-list-bounds-$bounds_case-$backend_lower.stdout" 2> "$TMP/local-list-bounds-$bounds_case-$backend_lower.stderr" ) 2>/dev/null; rc=$?; set -e
			printf '%s\n' "$rc" > "$TMP/local-list-bounds-$bounds_case-$backend_lower.status"
			(( rc != 0 )) || { printf 'error: %s accepted a %s out-of-bounds list read\n' "$backend" "$bounds_case" >&2; return 1; }
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/local-lists-direct.$suffix" "$TMP/local-lists-llvm.$suffix" || {
			printf 'error: direct and LLVM differ for local lists (%s)\n' "$suffix" >&2; return 1;
		}
	done
	for bounds_case in high negative; do
		cmp -s "$TMP/local-list-bounds-$bounds_case-direct.stdout" "$TMP/local-list-bounds-$bounds_case-llvm.stdout" || {
			printf 'error: direct and LLVM stdout differs for %s list bounds failure\n' "$bounds_case" >&2; return 1;
		}
		for backend_lower in direct llvm; do
			sed -E 's/at [0-9]+/at <address>/' "$TMP/local-list-bounds-$bounds_case-$backend_lower.stderr" > "$TMP/local-list-bounds-$bounds_case-$backend_lower.normalized"
		done
		cmp -s "$TMP/local-list-bounds-$bounds_case-direct.normalized" "$TMP/local-list-bounds-$bounds_case-llvm.normalized" || {
			printf 'error: direct and LLVM %s bounds diagnostics differ\n' "$bounds_case" >&2; return 1;
		}
		cmp -s "$TMP/local-list-bounds-$bounds_case-direct.status" "$TMP/local-list-bounds-$bounds_case-llvm.status" || {
			printf 'error: direct and LLVM process status differs for %s list bounds failure\n' "$bounds_case" >&2; return 1;
		}
	done
	printf 'local-list check: construction, nil/empty, aliasing, mutation, widths, booleans, packed bytes and bounds match both backends\n'
}

check_negative_list_ranges() {
	local work="$TMP/negative-list-ranges" type value backend rc timeout fixture
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || return 1
	mkdir -p "$work"
	for type in int8 int16 int32 byte; do
		case "$type" in
			int8) value=-129 ;;
			int16) value=-32769 ;;
			int32) value=-2147483649 ;;
			byte) value=-1 ;;
		esac
		fixture="$work/$type.meh"
		printf 'fn main() { values:[]%s = [%s] }\n' "$type" "$value" > "$fixture"
		for backend in darwin-arm64 llvm; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$type-$backend-cache" \
				"$timeout" -k 10 60 "$MEHC" build "$fixture" -o "$work/$type-$backend.o" --force > "$work/$type-$backend.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$work/$type-$backend.o" ]] || ! grep -Fq "$fixture:1:" "$work/$type-$backend.log" || ! grep -Fq 'error:' "$work/$type-$backend.log"; then
				cat "$work/$type-$backend.log" >&2
				printf 'error: %s accepted an out-of-range negative %s list element or failed without a source diagnostic\n' "$backend" "$type" >&2
				return 1
			fi
		done
	done
	printf 'negative-list range check: signed overflow and negative unsigned literals are rejected by both backends\n'
}

check_list_calls() {
	local fixture="$DIR/list_calls.meh" backend backend_lower executable rc
	printf 'scalar list calls ok\n' > "$TMP/list-calls.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/list-calls-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/list-calls-direct-cache" "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/list-calls-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/list-calls-$backend_lower.stdout" 2> "$TMP/list-calls-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/list-calls-$backend_lower.status"
		cmp -s "$TMP/list-calls.expected" "$TMP/list-calls-$backend_lower.stdout" || { printf 'error: %s scalar-list stdout differs\n' "$backend" >&2; return 1; }
		[[ ! -s "$TMP/list-calls-$backend_lower.stderr" && "$rc" == 0 ]] || { printf 'error: %s scalar-list fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/list-calls-direct.$suffix" "$TMP/list-calls-llvm.$suffix" || { printf 'error: direct and LLVM differ for scalar-list calls (%s)\n' "$suffix" >&2; return 1; }
	done
	printf 'list-call check: integer, boolean, string and nested-list parameters/returns, nil forwarding, mutation aliasing and iteration match both backends\n'
}

check_atomic_loads() {
	check_marked_output atomic_loads "$DIR/atomic_loads.meh" no
	check_verbose_direct "$DIR/atomic_loads.meh" 0 atomic-loads 60
	local backend operation source expected timeout rc work="$TMP/atomic-load-invalid"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	for operation in rawAtomicLoad32 rawAtomicLoad64 rawCpuRelax; do
		source="$operation()"
		expected="$operation() accepts one address"
		if [[ "$operation" == rawCpuRelax ]]; then
			source="$operation(uint64(0))"
			expected="$operation() accepts no arguments"
		fi
		printf '@unsafe\nfn main() {\n %s\n}\n' "$source" > "$work/main.meh"
		for backend in llvm darwin-arm64; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$operation-$backend-cache" \
				"$timeout" -k 5 60 "$MEHC" build "$work/main.meh" --force -o "$work/rejected" > "$work/$operation-$backend.log" 2>&1
			rc=$?
			set -e
			if (( rc != 1 )) || [[ -e "$work/rejected" ]] ||
				! grep -Fq "$work/main.meh:3" "$work/$operation-$backend.log" ||
				! grep -Fq "$expected" "$work/$operation-$backend.log"; then
				cat "$work/$operation-$backend.log" >&2; return 1
			fi
		done
	done
	printf 'atomic load checks: 32-bit zero extension, 64-bit bits, nested addresses, loop reloads, coroutine writes and invalid arity match LLVM\n'
}

check_atomics() {
	local fixture="$DIR/atomics.meh" backend backend_lower executable rc timeout selected_backend instruction
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: atomic checks require timeout or gtimeout\n' >&2; return 1; }
	printf 'atomic add ok\n' > "$TMP/atomics.expected"
	printf 'atomic add stderr ok\n' > "$TMP/atomics.expected.stderr"
	mkdir -p "$TMP/atomic-invalid"
	printf '@unsafe\nfn main() int64\n{\n\tret rawAtomicAdd32(uint64(0))\n}\n' > "$TMP/atomic-invalid/main.meh"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/atomics-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/atomics-direct-cache" "$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/atomics-llvm-cache" "$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$timeout" 10 "$executable" > "$TMP/atomics-$backend_lower.stdout" 2> "$TMP/atomics-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/atomics-$backend_lower.status"
		cmp -s "$TMP/atomics.expected" "$TMP/atomics-$backend_lower.stdout" || { printf 'error: %s atomic stdout differs\n' "$backend" >&2; return 1; }
		cmp -s "$TMP/atomics.expected.stderr" "$TMP/atomics-$backend_lower.stderr" && [[ "$rc" == 0 ]] || { printf 'error: %s atomic fixture failed\n' "$backend" >&2; return 1; }
		selected_backend=llvm
		if [[ "$backend" == direct ]]; then selected_backend=darwin-arm64; fi
		set +e
		MEH_BACKEND="${selected_backend#darwin-arm64}" MEH_CACHE_DIR="$TMP/atomic-invalid/$backend_lower-cache" \
			"$timeout" 20 "$MEHC" build "$TMP/atomic-invalid/main.meh" -o "$TMP/atomic-invalid/$backend_lower" --force > "$TMP/atomic-invalid/$backend_lower.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" != 1 || -e "$TMP/atomic-invalid/$backend_lower" ]] ||
			! grep -Fq "$TMP/atomic-invalid/main.meh:4:1: error: rawAtomicAdd32() accepts an address and a delta" "$TMP/atomic-invalid/$backend_lower.log"; then
			printf 'error: %s atomic arity check failed without a source-labelled diagnostic\n' "$backend" >&2
			cat "$TMP/atomic-invalid/$backend_lower.log" >&2; return 1
		fi
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/atomics-direct.$suffix" "$TMP/atomics-llvm.$suffix" || { printf 'error: direct and LLVM differ for atomic add (%s)\n' "$suffix" >&2; return 1; }
	done
	"$OBJDUMP" --disassemble "$TMP/atomics-direct" > "$TMP/atomics-direct.asm"
	for instruction in 'ldaxr.*w11' 'stlxr.*w13, w12' 'sxtw.*x0, w12' 'ldaxr.*x11' 'stlxr.*w13, x12'; do
		grep -Eq "$instruction" "$TMP/atomics-direct.asm" || { printf 'error: direct atomic instruction missing: %s\n' "$instruction" >&2; return 1; }
	done
	printf 'atomic check: 32/64-bit results, signed overflow, truncated deltas, adjacent memory, nested calls and acquire/release instructions match LLVM semantics\n'
}
