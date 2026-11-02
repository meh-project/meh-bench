check_atomic_cas() {
	local fixture="$DIR/atomic_cas.meh" backend executable rc work="$TMP/atomic-cas" timeout suffix instruction
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: atomic CAS checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'atomic cas ok\n' > "$work/expected.stdout"
	printf 'atomic cas stderr ok\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$backend.build.log" 2>&1 || { cat "$work/$backend.build.log" >&2; return 1; }
		set +e
		"$timeout" 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { printf 'error: %s atomic CAS returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || return 1
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1
	done
	"$OBJDUMP" --disassemble "$work/darwin-arm64" > "$work/direct.asm"
	for instruction in 'ldaxr.*w12' 'stlxr.*w13, w11' 'cbnz.*w13' 'clrex' 'sxtw.*x0, w12'; do
		grep -Eq "$instruction" "$work/direct.asm" || { printf 'error: direct CAS instruction missing: %s\n' "$instruction" >&2; return 1; }
	done
	printf '@unsafe\nfn main() int64 {\n\tret rawAtomicCAS32(uint64(0), 1.5, 2)\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
		! grep -Fq 'requires integer rawAtomicCAS32 argument 2' "$work/unsupported.log" || ! grep -Fq "$work/unsupported.meh:3" "$work/unsupported.log"; then
		cat "$work/unsupported.log" >&2; return 1
	fi
	printf '@unsafe\nfn unused(storage:uint64) int64 { ret rawAtomicCAS32(storage, 1.5, 2) }\nfn main() int64 { ret 0 }\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 60 "$MEHC" build "$work/unused.meh" -o "$work/unused" --force > "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	"$timeout" 10 "$work/unused" > "$work/unused.stdout" 2> "$work/unused.stderr"
	[[ ! -s "$work/unused.stdout" && ! -s "$work/unused.stderr" ]] || return 1
	printf '@unsafe\nfn main() int64 { ret rawAtomicCAS32(uint64(0), 0) }\n' > "$work/arity.meh"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/arity-$backend-cache" \
			"$timeout" 20 "$MEHC" build "$work/arity.meh" -o "$work/arity-$backend" --force > "$work/arity-$backend.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" != 1 || -e "$work/arity-$backend" ]] ||
			! grep -Fq "$work/arity.meh:2" "$work/arity-$backend.log" || ! grep -Fq 'rawAtomicCAS32() accepts an address, an expected value and a replacement value' "$work/arity-$backend.log"; then
			cat "$work/arity-$backend.log" >&2; return 1
		fi
	done
	# The generated entry point requires the matching runtime's ABI checks and
	# startup functions. Build its sibling C source through the normal driver.
	MEH_BACKEND= MEH_CACHE_DIR="$work/concurrent-cache" \
		"$timeout" 120 "$MEHC" build "$DIR/atomic_cas_concurrency/main.meh" \
		--stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib \
		-o "$work/concurrent" --force > "$work/concurrent.log" 2>&1 || { cat "$work/concurrent.log" >&2; return 1; }
	printf 'atomic cas contention ok\n' > "$work/concurrent.expected"
	"$timeout" 10 "$work/concurrent" > "$work/concurrent.stdout" 2> "$work/concurrent.stderr"
	cmp -s "$work/concurrent.expected" "$work/concurrent.stdout" && [[ ! -s "$work/concurrent.stderr" ]] || return 1
	printf 'atomic CAS check: success/failure, sign extension, truncation, adjacent memory, nested calls, loops and concurrent retries match the specified semantics; unsupported arguments are diagnosed and unused code is ignored\n'
}

check_class_list_identity() {
	local fixture="$DIR/class_list_identity/main.meh" backend executable rc work="$TMP/class-list-identity" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: class-list identity checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'class list identity ok\n' > "$work/expected.stdout"
	printf 'class list identity stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s class-list identity returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s class-list identity %s differs\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1
	done
	printf 'class First { value:int64 }\nclass Second { value:int64 }\nfn main() int64 {\n\tvalues:[]First = new([]Second)\n\tret 0\n}\n' > "$work/incompatible.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/incompatible-cache" \
		"$timeout" 60 "$MEHC" build "$work/incompatible.meh" -o "$work/incompatible.o" --force > "$work/incompatible.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/incompatible.o" ]] ||
		! grep -Fq "$work/incompatible.meh:4" "$work/incompatible.log"; then
		cat "$work/incompatible.log" >&2; return 1
	fi
	printf 'class-list identity check: qualified initialisers, fields, parameters, returns, pairs, aliases, nested lists and loops match both backends; distinct classes remain incompatible and unused unsupported code is ignored\n'
}

check_scalar_any() {
	check_string_memory class_any "$DIR/class_any.meh" no source-runtime "" "" yes
	check_string_memory collection_any "$DIR/collection_any.meh" no source-runtime "" "" yes
	local fixture="$DIR/scalar_any.meh" backend executable rc work="$TMP/scalar-any" timeout suffix label
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar any checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'scalar any ok\n' > "$work/expected.stdout"
	printf 'scalar any stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s scalar any returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s scalar any %s differs\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1
	done
	printf 'fn main() int64 {\n\tvalues = new(map[string]any)\n\tvalues["list"] = new([]chan[chan[int64]])\n\tret 0\n}\n' > "$work/boxing.meh"
	printf 'fn main() int64 {\n\tvalues = new(map[string]any)\n\tvalue, ok = values["list":[]chan[chan[int64]]]\n\tret 0\n}\n' > "$work/assertion.meh"
	for label in boxing assertion; do
		set +e
		MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-cache" \
			"$timeout" 60 "$MEHC" build "$work/$label.meh" -o "$work/$label.o" --force > "$work/$label.log" 2>&1
		rc=$?
		set -e
		if (( rc != 0 )) || [[ ! -s "$work/$label.o" ]]; then cat "$work/$label.log" >&2; return 1; fi
	done
	printf 'fn consume(value:any) int64 { if value == nil { ret 1 }; ret 0 }\nfn main() int64 { ret consume(7) }\n' > "$work/parameter.meh"
	printf 'fn main() int64 { value:any = 7; if value == nil { ret 1 }; ret 0 }\n' > "$work/local.meh"
	for label in parameter local; do
		MEH_BACKEND= MEH_CACHE_DIR="$work/$label-cache" \
			"$timeout" 60 "$MEHC" build "$work/$label.meh" -o "$work/$label" --force > "$work/$label.log" 2>&1 || { cat "$work/$label.log" >&2; return 1; }
		"$timeout" 10 "$work/$label" > "$work/$label.stdout" 2> "$work/$label.stderr"
		[[ ! -s "$work/$label.stdout" && ! -s "$work/$label.stderr" ]] || return 1
	done
	printf 'scalar any check: boxing, typed/raw map reads, nil, copies, fields, nested calls, loops, replacements and release match both backends; nested-channel payloads compile and unused code is ignored\n'
}

check_any_channels() {
	check_marked_output any_channels "$DIR/any-channels.meh" no source-runtime
	local work="$TMP/any-channel-transfer" backend rc
	mkdir -p "$work"
	printf 'fn invalid() {\n\tchannel = new(chan[int64], 1)\n\tboxed:any = channel\n}\nfn main() { invalid() }\n' > "$work/invalid.meh"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			gtimeout -k 5 60 "$MEHC" build "$work/invalid.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		[[ "$rc" == 1 && ! -e "$work/$backend" ]] && \
			grep -Fq 'boxing a channel as any requires take(channel)' "$work/$backend.log" || {
			cat "$work/$backend.log" >&2; return 1;
		}
	done
	grep -Fq "$work/invalid.meh:3" "$work/darwin-arm64.log" || return 1
	sed 's/fn main() { invalid() }/fn main() {}/' "$work/invalid.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		gtimeout -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	printf 'any channel check: transferred ownership, typed assertions and box cleanup match; untransferred channels are rejected\n'
}

check_float32_any() {
	check_string_memory float32_any "$DIR/float32_any.meh" no source-runtime
	check_verbose_direct "$DIR/float32_any.meh" 0 float32-any 60
}

check_map_literal_guards() {
	local work="$TMP/map-literal-guards" form expression rc
	mkdir -p "$work"
	for form in channel list; do
		expression='map[string]chan[chan[int64]]{ "value": new(chan[chan[int64]], 1) }'
		if [[ "$form" == list ]]; then
			expression='map[string][]chan[chan[int64]]{ "value": [new(chan[chan[int64]], 1)] }'
		fi
		printf 'fn unsupported() {\n\tvalues = %s\n}\nfn main() { unsupported() }\n' "$expression" > "$work/$form.meh"
		set +e
		MEH_BACKEND= MEH_CACHE_DIR="$work/$form-cache" \
			gtimeout -k 10 60 "$MEHC" build "$work/$form.meh" -o "$work/$form" --force > "$work/$form.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" != 0 || ! -x "$work/$form" ]]; then cat "$work/$form.log" >&2; return 1; fi
		sed 's/fn main() { unsupported() }/fn main() {}/' "$work/$form.meh" > "$work/unused-$form.meh"
		MEH_BACKEND= MEH_CACHE_DIR="$work/unused-$form-cache" \
			gtimeout -k 10 60 "$MEHC" build "$work/unused-$form.meh" -o "$work/unused-$form" --force > "$work/unused-$form.log" 2>&1 || { cat "$work/unused-$form.log" >&2; return 1; }
		gtimeout -k 10 10 "$work/unused-$form" > "$work/unused-$form.stdout" 2> "$work/unused-$form.stderr"
		[[ ! -s "$work/unused-$form.stdout" && ! -s "$work/unused-$form.stderr" ]] || { printf 'error: unused map literal wrote output\n' >&2; return 1; }
	done
	printf 'map literal checks: nested channel and list values compile; unused helpers are ignored\n'
}

check_map_compound() {
	check_string_memory map_compound_assignments "$DIR/map_compound_assignments.meh" no
	local work="$TMP/map-compound-guards" backend rc
	mkdir -p "$work"
	printf 'fn unsupported(values:map[string]bool) {\n\tvalues["key"] += true\n}\nfn main() { values:map[string]bool; unsupported(values) }\n' > "$work/unsupported.meh"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			gtimeout -k 5 60 "$MEHC" build "$work/unsupported.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" != 1 || -e "$work/$backend" ]] ||
			! grep -Fq 'compound assignment requires a numeric target' "$work/$backend.log" ||
			! grep -Fq "$work/unsupported.meh:2" "$work/$backend.log"; then
			printf 'error: invalid map compound failed without a source-labelled diagnostic\n' >&2
			cat "$work/$backend.log" >&2; return 1
		fi
	done
	printf 'map compound check: scalar operators, error-key identity, evaluation order, replacement lifetimes and narrow wrapping match both backends; nonnumeric updates are rejected by the analyser\n'
}

check_maps() {
	check_map_compound
	check_map_literal_guards
	check_string_memory map_literals "$DIR/map_literals.meh" no source-runtime "" "" yes
	local fixture="$DIR/maps.meh" backend backend_lower executable rc
	printf 'scalar maps ok\n' > "$TMP/maps.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/maps-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/maps-direct-cache" gtimeout -k 10 60 "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/maps-llvm-cache" gtimeout -k 10 60 "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; gtimeout -k 10 10 "$executable" > "$TMP/maps-$backend_lower.stdout" 2> "$TMP/maps-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/maps-$backend_lower.status"
		cmp -s "$TMP/maps.expected" "$TMP/maps-$backend_lower.stdout" || { printf 'error: %s map output differs\n' "$backend" >&2; return 1; }
		[[ ! -s "$TMP/maps-$backend_lower.stderr" && "$rc" == 0 ]] || { printf 'error: %s map fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/maps-direct.$suffix" "$TMP/maps-llvm.$suffix" || { printf 'error: direct and LLVM differ for scalar maps (%s)\n' "$suffix" >&2; return 1; }
	done
	printf 'map check: scalar construction, indexed reads and writes, and aliasing match both backends\n'
}

check_value_assignments() {
	local fixture="$DIR/value_assignments.meh" backend executable rc work="$TMP/value-assignments" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: value assignment checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'value assignments ok\n' > "$work/expected.stdout"
	printf 'value assignments stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s value assignment fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s value assignment %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for value assignments (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn main() int64 { callback:fn () int64; first, second = callback, 0; ret second }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 20 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" != 1 || -e "$work/unsupported" ]] ||
		! grep -Fq "single-word values in ordinary multi-assignment to 'first'" "$work/unsupported.log" ||
		! grep -Fq "$work/unsupported.meh:1" "$work/unsupported.log"; then
		printf 'error: unsupported value assignment failed without a prompt source-labelled diagnostic\n' >&2
		cat "$work/unsupported.log" >&2; return 1
	fi
	printf 'fn unused() { callback:fn () int64; first, second = callback, 0 }\nfn main() int64 { ret 0 }\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 20 "$MEHC" build "$work/unused.meh" -o "$work/unused" --force > "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	"$timeout" 10 "$work/unused" > "$work/unused.stdout" 2> "$work/unused.stderr"
	[[ ! -s "$work/unused.stdout" && ! -s "$work/unused.stderr" ]] || { printf 'error: unused value assignment wrote unexpected output\n' >&2; return 1; }
	printf 'value assignment check: locals, globals, swaps, tuple literals, evaluation order, discards, narrow integers, floats, references and scopes match both backends; unsupported values are diagnosed and unused code is ignored\n'
}

check_multi_results() {
	check_marked_output numeric_result_destinations "$DIR/numeric_result_destinations.meh" no
	local fixture="$DIR/multi_results.meh" backend backend_lower executable rc
	printf 'multi results ok\n' > "$TMP/multi-results.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/multi-results-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/multi-results-direct-cache" "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/multi-results-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/multi-results-$backend_lower.stdout" 2> "$TMP/multi-results-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/multi-results-$backend_lower.status"
		cmp -s "$TMP/multi-results.expected" "$TMP/multi-results-$backend_lower.stdout" || { printf 'error: %s multi-result stdout differs\n' "$backend" >&2; return 1; }
		[[ ! -s "$TMP/multi-results-$backend_lower.stderr" && "$rc" == 0 ]] || { printf 'error: %s multi-result fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/multi-results-direct.$suffix" "$TMP/multi-results-llvm.$suffix" || { printf 'error: direct and LLVM differ for three-result return ABI (%s)\n' "$suffix" >&2; return 1; }
	done
	[[ "$(cat "$TMP/multi-results-direct.status")" == 0 ]] || { printf 'error: three-result fixture returned the wrong status\n' >&2; return 1; }
	printf 'multi-result check: three-value returns and assignments match both backends\n'
}

check_nested_format_output() {
	local fixture="$DIR/nested_format_output.meh" backend executable rc work="$TMP/nested-format-output" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: nested format checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf '42\n0007\nff end\n2\ntrue\n42\n42 true done\nnested format output ok\n' > "$work/expected.stdout"
	printf '42\nfalse\nerror 7 end\nnested format stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s nested format fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s nested format %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for nested formatting (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'nested format output check: first arguments, placeholders, numeric/boolean expressions and stdout/stderr newline modes match both backends\n'
}

check_integer_formatting_boundaries() {
	check_marked_output integer_formatting_boundaries "$DIR/integer_formatting_boundaries.meh" yes "" "" "" yes
}

check_format_values() {
	local fixture="$DIR/format_values.meh" backend executable rc work="$TMP/format-values" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: format checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'format values ok\n' > "$work/expected.stdout"
	printf 'format values stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s format fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s format %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for format (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'class NotFormat {}\nfn main() int64 { value = format("{}", new NotFormat); ret len(value) }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 20 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" != 1 || -e "$work/unsupported" ]] ||
		! grep -Fq "format cannot format struct NotFormat" "$work/unsupported.log" ||
		! grep -Fq "$work/unsupported.meh:2" "$work/unsupported.log"; then
		printf 'error: unsupported format failed without a prompt source-labelled diagnostic\n' >&2
		cat "$work/unsupported.log" >&2; return 1
	fi
	local spec="" values="" i
	for ((i = 0; i < 94; i++)); do spec+='{}'; values+=', items'; done
	printf 'fn main() int64 { items = new([]int64); value = format("%s"%s); ret len(value) }\n' "$spec" "$values" > "$work/list-limit.meh"
	set +e
	MEH_BACKEND= MEH_CACHE_DIR="$work/list-limit-cache" \
		"$timeout" 20 "$MEHC" build "$work/list-limit.meh" -o "$work/list-limit" --force > "$work/list-limit.log" 2>&1
	rc=$?
	set -e
	if [[ "$rc" != 1 || -e "$work/list-limit" ]] ||
		! grep -Fq 'supports at most 93 list arguments to format' "$work/list-limit.log" ||
		! grep -Fq "$work/list-limit.meh:1" "$work/list-limit.log"; then
		printf 'error: format list-tag limit failed without a prompt source-labelled diagnostic\n' >&2
		cat "$work/list-limit.log" >&2; return 1
	fi
	printf 'fn unused() string { ret format("{}", 7) }\nfn main() int64 { ret 0 }\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 20 "$MEHC" build "$work/unused.meh" -o "$work/unused" --force > "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	"$timeout" 10 "$work/unused" > "$work/unused.stdout" 2> "$work/unused.stderr"
	[[ ! -s "$work/unused.stdout" && ! -s "$work/unused.stderr" ]] || { printf 'error: unused format wrote unexpected output\n' >&2; return 1; }
	printf 'format check: precision, bases, padding, colours, dynamic strings, nested calls, scalar, collection and channel-list values, nil strings/errors, methods, pairs and loops match both backends; unsupported arguments are diagnosed and unused format helpers are ignored\n'
}

check_return_forwarding() {
	local fixture="$DIR/return_forwarding.meh" backend executable rc work="$TMP/return-forwarding" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: return forwarding checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'return forwarding ok\n' > "$work/expected.stdout"
	printf 'return forwarding stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s return forwarding fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s return forwarding %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for return forwarding (%s)\n' "$suffix" >&2; return 1;
		}
	done
	check_marked_output interface_channel_record_arguments "$DIR/interface_channel_record_arguments.meh" no source-runtime "" "" yes
	printf 'return forwarding check: recursive, direct, class, interface, function-value and indirect calls, mixed registers, indirect results, narrowing, scopes, defers and channel-bearing interface arguments match both backends\n'
}

check_interface_forwarding() {
	local fixture="$DIR/interfaces.meh" backend backend_lower executable rc
	printf 'interface forwarding ok\n' > "$TMP/interfaces.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/interfaces-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/interfaces-direct-cache" "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/interfaces-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/interfaces-$backend_lower.stdout" 2> "$TMP/interfaces-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/interfaces-$backend_lower.status"
		cmp -s "$TMP/interfaces.expected" "$TMP/interfaces-$backend_lower.stdout" || { printf 'error: %s interface output differs\n' "$backend" >&2; return 1; }
		[[ ! -s "$TMP/interfaces-$backend_lower.stderr" && "$rc" == 0 ]] || { printf 'error: %s interface fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/interfaces-direct.$suffix" "$TMP/interfaces-llvm.$suffix" || { printf 'error: direct and LLVM differ for interface forwarding (%s)\n' "$suffix" >&2; return 1; }
	done
	printf 'interface check: nil interface values forward through direct calls with two-word ABI parity\n'
}

check_class_methods() {
	local fixture="$DIR/class_methods.meh" backend backend_lower executable rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	printf 'class method call ok\n' > "$TMP/class-methods.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/class-methods-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/class-methods-direct-cache" "$timeout" -k 10 60 "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/class-methods-llvm-cache" "$timeout" -k 10 60 "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$timeout" -k 2 10 "$executable" > "$TMP/class-methods-$backend_lower.stdout" 2> "$TMP/class-methods-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/class-methods-$backend_lower.status"
		cmp -s "$TMP/class-methods.expected" "$TMP/class-methods-$backend_lower.stdout" || { printf 'error: %s class-method stdout differs\n' "$backend" >&2; return 1; }
		[[ ! -s "$TMP/class-methods-$backend_lower.stderr" && "$rc" == 0 ]] || { printf 'error: %s class-method fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/class-methods-direct.$suffix" "$TMP/class-methods-llvm.$suffix" || { printf 'error: direct and LLVM differ for class methods (%s)\n' "$suffix" >&2; return 1; }
	done
	printf 'class-method check: receiver-typed dispatch and scalar method arguments match both backends\n'
}

check_interface_dispatch() {
	check_marked_output interface_void_calls
	local fixture="$DIR/interface_dispatch.meh" backend backend_lower executable rc
	printf 'interface dispatch ok\n' > "$TMP/interface-dispatch.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/interface-dispatch-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/interface-dispatch-direct-cache" "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/interface-dispatch-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/interface-dispatch-$backend_lower.stdout" 2> "$TMP/interface-dispatch-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/interface-dispatch-$backend_lower.status"
		cmp -s "$TMP/interface-dispatch.expected" "$TMP/interface-dispatch-$backend_lower.stdout" || { printf 'error: %s interface-dispatch stdout differs\n' "$backend" >&2; return 1; }
		[[ ! -s "$TMP/interface-dispatch-$backend_lower.stderr" && "$rc" == 0 ]] || { printf 'error: %s interface-dispatch fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/interface-dispatch-direct.$suffix" "$TMP/interface-dispatch-llvm.$suffix" || { printf 'error: direct and LLVM differ for interface dispatch (%s)\n' "$suffix" >&2; return 1; }
	done
	printf 'interface dispatch check: class-to-interface conversion and dynamic method-table calls match both backends\n'
}

check_runtime_lists() {
	local fixture="$DIR/runtime_lists.meh" backend executable rc
	for backend in direct llvm; do
		executable="$TMP/runtime-lists-$backend"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/runtime-lists-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/runtime-lists-llvm-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/runtime-lists-$backend.stdout" 2> "$TMP/runtime-lists-$backend.stderr"; rc=$?; set -e
		[[ ! -s "$TMP/runtime-lists-$backend.stderr" ]] || {
			printf 'error: %s wrote unexpected runtime-list diagnostics\n' "$backend" >&2; return 1;
		}
		(( rc == 0 )) || { printf 'error: %s returned %d for runtime-list fixture\n' "$backend" "$rc" >&2; return 1; }
	done
	cmp -s "$TMP/runtime-lists-direct.stdout" "$TMP/runtime-lists-llvm.stdout" || {
		printf 'error: direct and LLVM runtime-list output differs\n' >&2; return 1;
	}
	printf 'runtime-list check: direct and LLVM match two million indexed updates and reads\n'
}

check_imported_function_values() {
	local fixture="$DIR/imported_function_values/main.meh" backend executable rc work="$TMP/imported-function-values" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: imported function-value checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'imported function values ok\n' > "$work/expected.stdout"
	printf 'imported function values stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s imported function-value fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s imported function-value %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for imported function values (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'imported function-value check: class parameters, list arguments, named references, lambdas, stored callbacks, forwarded callbacks and error results match both backends\n'
}

check_interface_nil() {
	local fixture="$DIR/interface_nil.meh" backend executable rc work="$TMP/interface-nil" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: interface nil checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'interface nil comparisons ok\n' > "$work/expected.stdout"
	printf 'interface nil comparisons stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s interface nil fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s interface nil %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for interface nil comparisons (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'interface nil check: function and named interface locals, fields, both operand orders, short-circuit guards and condition loops match both backends\n'
}

check_function_pairs() {
	local fixture="$DIR/function_pairs.meh" backend executable rc work="$TMP/function-pairs" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: function pair checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'function pairs ok\n' > "$work/expected.stdout"
	printf 'function pairs stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s function pair fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s function pair %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for function pairs (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'function pair check: locals, parameters, fields, explicit indirect calls, lists, errors, discarded results and condition loops match both backends\n'
}

check_function_values() {
	local fixture="$DIR/function_values.meh" backend executable rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: function-value checks require timeout or gtimeout\n' >&2; return 1; }
	printf 'function value dispatch ok\n' > "$TMP/function-values.expected.stdout"
	for backend in direct llvm; do
		executable="$TMP/function-values-$backend"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/function-values-direct-cache" \
				"$timeout" -k 10 60 "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/function-values-llvm-cache" \
				"$timeout" -k 10 60 "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$timeout" -k 10 10 "$executable" > "$TMP/function-values-$backend.stdout" 2> "$TMP/function-values-$backend.stderr"; rc=$?; set -e
		cmp -s "$TMP/function-values.expected.stdout" "$TMP/function-values-$backend.stdout" || {
			printf 'error: %s function-value stdout differs from expected bytes\n' "$backend" >&2; return 1;
		}
		[[ ! -s "$TMP/function-values-$backend.stderr" ]] || {
			printf 'error: %s wrote unexpected function-value diagnostics\n' "$backend" >&2; return 1;
		}
		(( rc == 0 )) || { printf 'error: %s returned %d for function-value fixture\n' "$backend" "$rc" >&2; return 1; }
	done
	cmp -s "$TMP/function-values-direct.stdout" "$TMP/function-values-llvm.stdout" || {
		printf 'error: direct and LLVM function-value output differs\n' >&2; return 1;
	}
	printf 'function-value check: typed and inferred references and no-capture lambdas match both backends\n'
}

check_default_borrow_callback() {
	check_marked_output default_borrow_callback "$DIR/default_borrow_callback.meh" yes "" "" "" yes
}

check_take_function_values() {
	local fixture="$DIR/take_function_values.meh" negative="$DIR/take_function_value_use_after_take.meh"
	local work="$TMP/take-function-values" backend executable rc timeout suffix variant negative_source line stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: take function-value checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'take function-value regression ok\n' > "$work/expected.stdout"
	printf 'take function-value regression stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
	sed 's/\tcallback = takeFnRegressionTransfer/\tcallback:fn (value:take TakeFnRegressionRecord) = takeFnRegressionTransfer/' \
		"$negative" > "$work/explicit-use-after-take.meh"
	cat > "$work/field-use-after-take.meh" <<'EOF'
mut TakeFnRegressionGlobal:TakeFnRegressionRecord
class TakeFnRegressionPayload { value:int64; fn init(value:int64) { self.value = value } }
struct TakeFnRegressionRecord { code:int64; payload:TakeFnRegressionPayload }
class TakeFnRegressionBox { callback:fn (value:take TakeFnRegressionRecord) }
@manual
fn takeFnRegressionTransfer(value:take TakeFnRegressionRecord) { TakeFnRegressionGlobal = move(value) }
fn main() int64
{
	box = new TakeFnRegressionBox
	box.callback = takeFnRegressionTransfer
	source = new TakeFnRegressionRecord{code:7, payload:new TakeFnRegressionPayload(7)}
	box.callback(source)
	println(source.code)
	ret 0
}
EOF
	cat > "$work/global-use-after-take.meh" <<'EOF'
mut TakeFnRegressionGlobal:TakeFnRegressionRecord
mut TakeFnRegressionCallback:fn (value:take TakeFnRegressionRecord)
class TakeFnRegressionPayload { value:int64; fn init(value:int64) { self.value = value } }
struct TakeFnRegressionRecord { code:int64; payload:TakeFnRegressionPayload }
@manual
fn takeFnRegressionTransfer(value:take TakeFnRegressionRecord) { TakeFnRegressionGlobal = move(value) }
fn main() int64
{
	TakeFnRegressionCallback = takeFnRegressionTransfer
	source = new TakeFnRegressionRecord{code:7, payload:new TakeFnRegressionPayload(7)}
	TakeFnRegressionCallback(source)
	println(source.code)
	ret 0
}
EOF
	sed -e '/^@manual$/d' \
		-e 's/^fn takeFnRegressionTransfer(value:take TakeFnRegressionRecord)$/fn takeFnRegressionTransfer(value:take TakeFnRegressionRecord, duplicate:take TakeFnRegressionRecord)/' \
		-e 's/\tcallback(source)$/\tcallback(source, source)/' \
		"$negative" > "$work/duplicate-use-after-take.meh"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 10 90 "$MEHC" build "$fixture" -o "$executable" --runtime full \
			--stdlib "$stdlib" --static-runtime --static-stdlib --force > "$work/$backend.build.log" 2>&1; then
			cat "$work/$backend.build.log" >&2; return 1
		fi
		set +e
		MEH_LEAK=1 "$timeout" -k 2 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		if [[ "$rc" != 0 ]]; then
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2
			printf 'error: %s take function-value fixture returned %s\n' "$backend" "$rc" >&2; return 1
		fi
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				cat "$work/$backend.stdout" "$work/$backend.stderr" >&2
				printf 'error: %s take function-value %s differs\n' "$backend" "$suffix" >&2; return 1;
			}
		done
		for variant in inferred explicit field global duplicate; do
			case "$variant" in
				inferred) negative_source="$negative" ;;
				explicit) negative_source="$work/explicit-use-after-take.meh" ;;
				field) negative_source="$work/field-use-after-take.meh" ;;
				global) negative_source="$work/global-use-after-take.meh" ;;
				duplicate) negative_source="$work/duplicate-use-after-take.meh" ;;
			esac
			if [[ "$variant" == duplicate ]]; then
				line="$(awk '/callback\(source, source\)/ { print NR; exit }' "$negative_source")"
			else
				line="$(awk '/println\(source.code\)/ { print NR; exit }' "$negative_source")"
			fi
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-negative-$variant-cache" \
				"$timeout" -k 10 60 "$MEHC" build "$negative_source" -o "$work/$backend-negative-$variant.o" --force > "$work/$backend-negative-$variant.log" 2>&1
			rc=$?
			set -e
			if (( rc == 0 || rc == 124 || rc == 137 )) || [[ -e "$work/$backend-negative-$variant.o" ]] ||
				! grep -Fq "$negative_source:$line" "$work/$backend-negative-$variant.log" ||
				! grep -Eiq 'moved|consumed|ownership' "$work/$backend-negative-$variant.log"; then
				printf 'error: %s accepted %s use of a take function-value argument after transfer\n' "$backend" "$variant" >&2
				cat "$work/$backend-negative-$variant.log" >&2; return 1
			fi
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM take function-value %s differs\n' "$suffix" >&2; return 1;
		}
	done
	check_verbose_direct "$fixture" 1 take-function-values-object 60
	printf 'take function-value check: explicit and inferred, lambda, class-field and global callbacks transfer explicit-take and named arguments once; use after transfer and duplicate arguments are diagnosed\n'
}

check_function_reference_channels() {
	check_marked_output function_reference_channel_records "$DIR/function_reference_channel_records.meh" no no "" "" yes
	printf 'function-reference check: typed and inferred channel-record callbacks share fields and release their final owners once\n'
}

check_float_lists() {
	check_string_memory float_lists "$DIR/float_lists.meh" no
	local work="$TMP/float-list-rejection" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	printf 'fn main() {\n\tvalues:[]chan[chan[int64]] = nil\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/cache" \
		"$timeout" -k 5 20 "$MEHC" build "$work/unsupported.meh" -o "$work/rejected.o" --force > "$work/build.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/rejected.o" ]]; then cat "$work/build.log" >&2; return 1; fi
	printf 'fn unused(values:[]chan[chan[int64]]) []chan[chan[int64]] { ret values }\nfn main() {}\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	printf 'float list check: nested channel lists compile; unused signatures are ignored\n'
	printf 'mut Values:[]float64\nfn main() { Values = nil }\n' > "$work/implicit-runtime.meh"
	check_verbose_direct "$work/implicit-runtime.meh" 0 float-list-global-drop 60
	"$timeout" -k 5 10 "$TMP/verbose-float-list-global-drop" > "$work/runtime.stdout" 2> "$work/runtime.stderr"
	[[ ! -s "$work/runtime.stdout" && ! -s "$work/runtime.stderr" ]] || return 1
}

check_float_maps() {
	check_string_memory float_maps "$DIR/float_maps.meh" no
	check_string_memory float_map_keys "$DIR/float_map_keys.meh" no
	local work="$TMP/float-map-rejection" timeout rc label type
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || return 1
	mkdir -p "$work"
	for label in channel nested; do
		type='map[string]chan[chan[int64]]'
		if [[ "$label" == nested ]]; then type='map[string]chan[[]chan[chan[int64]]]'; fi
		printf 'fn main() {\n\tvalues = new(%s)\n}\n' "$type" > "$work/$label.meh"
		set +e
		MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-cache" \
			"$timeout" -k 5 20 "$MEHC" build "$work/$label.meh" -o "$work/$label.o" --force > "$work/$label.log" 2>&1
		rc=$?
		set -e
		if (( rc != 0 )) || [[ ! -s "$work/$label.o" ]]; then cat "$work/$label.log" >&2; return 1; fi
	done
	printf 'fn unused() map[string]chan[chan[int64]] { ret new(map[string]chan[chan[int64]]) }\nfn main() {}\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 5 20 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	printf 'mut Values:map[string]float64\nmut Empty:map[string]float64\nfn main() { Values = Empty }\n' > "$work/implicit-runtime.meh"
	check_verbose_direct "$work/implicit-runtime.meh" 0 float-map-global-drop 60
	"$timeout" -k 5 10 "$TMP/verbose-float-map-global-drop" > "$work/runtime.stdout" 2> "$work/runtime.stderr"
	[[ ! -s "$work/runtime.stdout" && ! -s "$work/runtime.stderr" ]] || return 1
	printf 'float map check: nested channel values compile; unused code is ignored and implicit global ownership resolves runtime\n'
}

check_float64() {
	check_marked_output unsigned_float_conversions "$DIR/unsigned_float_conversions.meh" no
	check_float_lists
	check_float_maps
	local fixture="$DIR/floats.meh" backend backend_lower executable rc
	printf 'float64 arithmetic ok\n' > "$TMP/floats.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/floats-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/floats-direct-cache" "$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/floats-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/floats-$backend_lower.stdout" 2> "$TMP/floats-$backend_lower.stderr"; rc=$?; set -e
		printf '%s\n' "$rc" > "$TMP/floats-$backend_lower.status"
		cmp -s "$TMP/floats.expected" "$TMP/floats-$backend_lower.stdout" || { printf 'error: %s float64 output differs\n' "$backend" >&2; return 1; }
		[[ ! -s "$TMP/floats-$backend_lower.stderr" && "$rc" == 0 ]] || { printf 'error: %s float64 fixture failed\n' "$backend" >&2; return 1; }
	done
	for suffix in stdout stderr status; do
		cmp -s "$TMP/floats-direct.$suffix" "$TMP/floats-llvm.$suffix" || { printf 'error: direct and LLVM differ for float64 arithmetic (%s)\n' "$suffix" >&2; return 1; }
	done
	printf 'float check: float64 arguments, returns, arithmetic and comparisons match both backends\n'
}

check_default_backend() {
	bash "$MEH_COMPILER_ROOT/tests/toolchain/backend_selection_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
}

# Runtime dependencies use LLVM even when the client programme is direct.
verbose_direct_programme_tools() {
	awk '
		$1 == "BUILD" && index($2, "/runtime-static/") && $NF == "compiling" {
			if (dependency) bad=1
			dependency=1
		}
		$1 == "BUILD" && index($2, "/runtime-static/") && $NF == "linked" { dependency=0 }
		!dependency {
			n=split($1, part, "/")
			if (part[n] == "llvm-mc") seen=1
			if (part[n] == "opt" || part[n] == "llc") bad=1
		}
		END { exit bad || !seen || dependency }
	' "$1"
}

check_verbose_direct() {
	local fixture="$1" object_only="$2" label="$3" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: bounded verbose checks require timeout or gtimeout\n' >&2; return 1; }
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY="$object_only" MEH_CACHE_DIR="$TMP/verbose-$label-cache" \
		"$timeout" "${4:-60}" "$MEHC" build "$fixture" -o "$TMP/verbose-$label" --force -v >"$TMP/verbose.out" 2>&1; then
		cat "$TMP/verbose.out" >&2; return 1
	fi
	if ! verbose_direct_programme_tools "$TMP/verbose.out"; then
		cat "$TMP/verbose.out" >&2
		printf 'error: direct programme must use llvm-mc; opt/llc are allowed only within completed static-runtime builds\n' >&2; return 1
	fi
	printf 'backend check: verbose direct %s programme uses llvm-mc; static-runtime commands checked separately\n' "$label"
}

check_integer_output() {
	local fixture="$DIR/integers.meh" backend executable rc
	cat > "$TMP/integers.expected" <<'EOF'
unsigned wrap
narrow and widen
conversion
unsigned comparisons
signed comparisons
unsigned division
signed division
modulo parity branches
unsigned compound and aliases
bitwise
shifts
signed compound and unary
unsigned unary
compound loop update
eight arguments
EOF
	for backend in direct LLVM; do
		executable="$TMP/integers-$backend"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/integers-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/integers-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/integers-$backend.stdout" 2> "$TMP/integers-$backend.stderr"; rc=$?; set -e
		cmp -s "$TMP/integers.expected" "$TMP/integers-$backend.stdout" || {
			printf 'error: %s integer output differs from expected bytes\n' "$backend" >&2; return 1;
		}
		[[ ! -s "$TMP/integers-$backend.stderr" ]] || { printf 'error: %s wrote unexpected integer diagnostics\n' "$backend" >&2; return 1; }
		(( rc == 0 )) || { printf 'error: %s returned %d for the integer fixture\n' "$backend" "$rc" >&2; return 1; }
	done
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/integers-direct-object-cache" \
		"$MEHC" build "$fixture" -o "$TMP/integers-direct.o" --force --static-runtime --static-stdlib
	"$OBJDUMP" -d "$TMP/integers-direct.o" > "$TMP/integers-direct.disassembly"
	grep -Eq 'tbnz[[:space:]]+[xw]0, #0x0,' "$TMP/integers-direct.disassembly" || {
		printf 'error: signed/unsigned modulo equality does not branch on the low bit\n' >&2; return 1;
	}
	grep -Eq 'tbz[[:space:]]+[xw]0, #0x0,' "$TMP/integers-direct.disassembly" || {
		printf 'error: signed/unsigned modulo inequality does not branch on the low bit\n' >&2; return 1;
	}
	printf 'integer check: direct and LLVM match integer operations, conversions and eight-argument calls\n'
}

check_narrow_returns() {
	check_marked_output narrow_returns "$DIR/narrow_returns.meh" no
}

check_local_binary_operands() {
	local object="$TMP/local-binary-operands.o" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: local-binary check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output local_binary_operands "$DIR/local_binary_operands.meh" no
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/local-binary-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$DIR/local_binary_operands.meh" -o "$object" --force \
		> "$TMP/local-binary-object.log" 2>&1 || { cat "$TMP/local-binary-object.log" >&2; return 1; }
	"$OBJDUMP" -d --disassemble-symbols=_difference "$object" > "$TMP/local-binary-difference.disassembly"
	awk '
		/mov[[:space:]]+x9, x0/ { saved=1; next }
		saved && /str[[:space:]]/ { bad=1 }
		saved && /sub[[:space:]]+x0, x9, x0/ { found=1; saved=0 }
		END { exit !(found && !bad) }
	' "$TMP/local-binary-difference.disassembly" || {
		printf 'error: direct local binary operands still use stack staging\n' >&2; return 1;
	}
	printf '199999990053700\n' > "$TMP/local-binary-recurrence.expected"
	check_marked_output local_binary_recurrence "$DIR/local_binary_recurrence.meh" no "" "$TMP/local-binary-recurrence.expected"
}
