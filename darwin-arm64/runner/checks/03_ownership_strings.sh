check_manual_deferred_predicate_mutation() {
	local backend fixture expected rc work="$TMP/manual-deferred-predicate-mutation"
	mkdir -p "$work"
	for fixture in manual_deferred_predicate_mutation_negative.meh manual_deferred_independent_branch_owner_effect_negative.meh; do
		if [[ "$fixture" == manual_deferred_predicate_mutation_negative.meh ]]; then
			expected='Boolean condition used to correlate manual deferred ownership paths is modified'
		else
			expected="use of moved value 'owner'"
		fi
		for backend in darwin-arm64 llvm; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/${fixture%.meh}-$backend-cache" \
				gtimeout -k 5 60 "$MEHC" build "$DIR/$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force \
				-o "$work/${fixture%.meh}-$backend" > "$work/${fixture%.meh}-$backend.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 ]] || ! grep -Fq "$expected" "$work/${fixture%.meh}-$backend.log" || \
				! grep -Eq "$fixture:[0-9]+" "$work/${fixture%.meh}-$backend.log"; then
				cat "$work/${fixture%.meh}-$backend.log" >&2
				printf 'error: %s accepted or misdiagnosed %s\n' "$backend" "$fixture" >&2
				return 1
			fi
		done
	done
	printf 'manual defer path safety: predicate mutation and branch ownership effects are rejected on both backends\n'
}

check_manual_loop_defers() {
	printf '42\nmanual loop defers ok\n' > "$TMP/manual-loop-defers.expected.stdout"
	check_marked_output manual_loop_defers "$DIR/manual_loop_defers.meh" yes "" "$TMP/manual-loop-defers.expected.stdout" "" yes
	printf '3\nmanual deferred borrowed-result coroutine ok\n' > "$TMP/manual-deferred-borrow-result.stdout"
	printf 'manual deferred borrowed-result coroutine stderr ok\n' > "$TMP/manual-deferred-borrow-result.stderr"
	printf 'manual deferred borrowed-result coroutine stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$TMP/manual-deferred-borrow-result-sanitizer.stderr"
	check_marked_output manual_deferred_borrow_result "$DIR/manual_deferred_borrow_result.meh" yes "" \
		"$TMP/manual-deferred-borrow-result.stdout" "$TMP/manual-deferred-borrow-result.stderr" yes
	check_defer_initializer_sanitizers manual_deferred_borrow_result "$DIR/manual_deferred_borrow_result.meh" \
		"$TMP/manual-deferred-borrow-result.stdout" "$TMP/manual-deferred-borrow-result-sanitizer.stderr"
	check_marked_output defer_take_list_parameter_cells "$DIR/defer_take_list_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_map_parameter_cells "$DIR/defer_take_map_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_set_parameter_cells "$DIR/defer_take_set_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_nullable_list_parameter_cells "$DIR/defer_take_nullable_list_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_nullable_map_parameter_cells "$DIR/defer_take_nullable_map_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_nullable_set_parameter_cells "$DIR/defer_take_nullable_set_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_channel_parameter_cells "$DIR/defer_take_channel_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_buffer_parameter_cells "$DIR/defer_take_buffer_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_class_parameter_cells "$DIR/defer_take_class_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_nullable_class_parameter_cells "$DIR/defer_take_nullable_class_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_nullable_any_parameter_cells "$DIR/defer_take_nullable_any_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_function_parameter_cells "$DIR/defer_take_function_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_interface_parameter_cells "$DIR/defer_take_interface_parameter_cells.meh" yes "" "" "" yes
	check_marked_output defer_take_nullable_interface_parameter_cells "$DIR/defer_take_nullable_interface_parameter_cells.meh" yes "" "" "" yes
	printf 'B\nA\ntake mutex loop defer ok\n' > "$TMP/defer-take-mutex.stdout"
	printf 'take mutex loop defer stderr ok\n' > "$TMP/defer-take-mutex.stderr"
	check_marked_output defer_take_mutex_parameter_cells "$DIR/defer_take_mutex_parameter_cells.meh" yes "" \
		"$TMP/defer-take-mutex.stdout" "$TMP/defer-take-mutex.stderr" yes
	printf '2\n1\ntake waitgroup loop defer ok\n' > "$TMP/defer-take-waitgroup.stdout"
	printf 'take waitgroup loop defer stderr ok\n' > "$TMP/defer-take-waitgroup.stderr"
	check_marked_output defer_take_waitgroup_parameter_cells "$DIR/defer_take_waitgroup_parameter_cells.meh" yes "" \
		"$TMP/defer-take-waitgroup.stdout" "$TMP/defer-take-waitgroup.stderr" yes
	check_manual_borrowed_coroutine_defer_rejections
	check_manual_loop_defer_sanitizers
	check_take_owned_loop_defer_sanitizers
}

check_manual_borrowed_coroutine_defer_rejections() {
	local label backend fixture expected rc sanitizer executable owner work="$TMP/manual-borrowed-coroutine-defer-errors"
	mkdir -p "$work"
	cat > "$work/pre-wait-owner.meh" <<'EOF'
@mod manual_borrowed_defer_pre_wait_owner
class Owner { value:int64 }
fn worker(owner:borrow[Owner]) { owner.value += 1 }
@manual fn run(owner:borrow[Owner]) {
	for i:int64 = 0; i < 1; i += 1 {
		handle = co worker(owner)
		defer { println(owner.value.str()); wait(handle) }
	}
}
fn main() { owner = new Owner; run(owner); free(owner) }
EOF
	cat > "$work/post-wait-handle.meh" <<'EOF'
@mod manual_borrowed_defer_post_wait_handle
class Owner { value:int64 }
fn worker(owner:borrow[Owner]) { owner.value += 1 }
@manual fn run(owner:borrow[Owner]) {
	for i:int64 = 0; i < 1; i += 1 {
		handle = co worker(owner)
		defer { wait(handle); wait(handle) }
	}
}
fn main() { owner = new Owner; run(owner); free(owner) }
EOF
	cat > "$work/post-wait-alias.meh" <<'EOF'
@mod manual_borrowed_defer_post_wait_alias
class Owner { value:int64 }
fn worker(owner:borrow[Owner]) { owner.value += 1 }
@manual fn run(owner:borrow[Owner]) {
	for i:int64 = 0; i < 1; i += 1 {
		handle = co worker(owner)
		alias = handle
		defer { wait(handle); wait(alias) }
	}
}
fn main() { owner = new Owner; run(owner); free(owner) }
EOF
	cat > "$work/mutated-owner.meh" <<'EOF'
@mod manual_borrowed_defer_mutated_owner
class Owner { value:int64 }
fn worker(owner:borrow[Owner]) { owner.value += 1 }
@manual fn run(owner:borrow[Owner]) {
	for i:int64 = 0; i < 1; i += 1 {
		handle = co worker(owner)
		defer { wait(handle); println(owner.value.str()) }
		owner.value = 9
	}
}
fn main() { owner = new Owner; run(owner); free(owner) }
EOF
	cat > "$work/pooled-owner.meh" <<'EOF'
@mod manual_borrowed_defer_pooled_owner
class Owner { value:int64 }
fn worker(owner:borrow[Owner]) { owner.value += 1 }
@manual fn run() {
	pool {
		owner = new Owner
		for i:int64 = 0; i < 1; i += 1 {
			handle = co worker(owner)
			defer { wait(handle) }
		}
	}
}
fn main() { run() }
EOF
	for owner in left right; do
		cat > "$work/mutated-$owner.meh" <<EOF
@mod manual_borrowed_defer_mutated_$owner
class Left { value:int64 }
class Right { value:int64 }
fn worker(left:borrow[Left], right:borrow[Right]) {
	left.value += 1
	right.value += 1
}
@manual
fn run(left:borrow[Left], right:borrow[Right]) {
	for i:int64 = 0; i < 1; i += 1 {
		handle = co worker(left, right)
		defer { wait(handle) }
		$owner.value = 9
	}
}
fn main() {
	left = new Left
	right = new Right
	run(left, right)
	free(left)
	free(right)
}
EOF
	done
	for label in pre-wait-owner post-wait-handle post-wait-alias mutated-owner pooled-owner; do
		fixture="$work/$label.meh"
		expected="borrowed or pooled coroutine handles cannot transfer to an ordinary manual defer"
		if [[ "$label" == mutated-owner ]]; then expected="cannot mutate a value while it is borrowed"; fi
		if [[ "$label" == pooled-owner ]]; then expected="coroutine handle 'handle' is not completed in manual function"; fi
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				gtimeout -k 5 60 "$MEHC" build "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$work/$label-$backend" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Eq "$(basename "$fixture"):[0-9]+" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	for owner in left right; do
		fixture="$work/mutated-$owner.meh"
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/mutated-$owner-$backend-cache" \
				gtimeout -k 5 60 "$MEHC" build "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$work/mutated-$owner-$backend" > "$work/mutated-$owner-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "cannot mutate a value while it is borrowed" "$work/mutated-$owner-$backend.log" && \
				grep -Eq "$(basename "$fixture"):[0-9]+" "$work/mutated-$owner-$backend.log" || { cat "$work/mutated-$owner-$backend.log" >&2; return 1; }
		done
	done
	printf '1\n' > "$work/nested-path.expected.stdout"
	printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/nested-path.expected.stderr"
	for sanitizer in none address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/nested-path-$backend-$sanitizer"
			build_args=(--force --runtime full --stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib)
			if [[ "$sanitizer" != none ]]; then build_args+=("--sanitize=$sanitizer"); fi
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/nested-path-$backend-$sanitizer-cache" \
				gtimeout -k 10 120 "$MEHC" build "$DIR/manual_deferred_nested_field_coroutine.meh" \
				"${build_args[@]}" -o "$executable" \
				> "$work/nested-path-$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/nested-path-$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 gtimeout -k 10 30 "$executable" > "$work/nested-path-$backend-$sanitizer.stdout" \
				2> "$work/nested-path-$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/nested-path.expected.stdout" "$work/nested-path-$backend-$sanitizer.stdout" || \
				! cmp -s "$work/nested-path.expected.stderr" "$work/nested-path-$backend-$sanitizer.stderr"; then
				printf 'error: %s nested-field deferred coroutine %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/nested-path-$backend-$sanitizer.stdout" "$work/nested-path-$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'manual nested-field deferred coroutine %s sanitizer passed on both backends\n' "$sanitizer"
	done
	printf '2\n' > "$work/two-roots.expected.stdout"
	printf 'manual two-root deferred coroutine stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/two-roots.expected.stderr"
	for sanitizer in none address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/two-roots-$backend-$sanitizer"
			build_args=(--force --runtime full --stdlib "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" --static-runtime --static-stdlib)
			if [[ "$sanitizer" != none ]]; then build_args+=("--sanitize=$sanitizer"); fi
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/two-roots-$backend-$sanitizer-cache" \
				gtimeout -k 10 120 "$MEHC" build "$DIR/manual_deferred_two_borrow_roots.meh" \
				"${build_args[@]}" -o "$executable" > "$work/two-roots-$backend-$sanitizer.build.log" 2>&1; then
				cat "$work/two-roots-$backend-$sanitizer.build.log" >&2; return 1
			fi
			set +e
			MEH_LEAK=1 gtimeout -k 10 30 "$executable" > "$work/two-roots-$backend-$sanitizer.stdout" \
				2> "$work/two-roots-$backend-$sanitizer.stderr"
			rc=$?
			set -e
			if [[ "$rc" != 0 ]] || ! cmp -s "$work/two-roots.expected.stdout" "$work/two-roots-$backend-$sanitizer.stdout" || \
				! cmp -s "$work/two-roots.expected.stderr" "$work/two-roots-$backend-$sanitizer.stderr"; then
				printf 'error: %s two-root deferred coroutine %s output, status or leak report differs\n' "$backend" "$sanitizer" >&2
				cat "$work/two-roots-$backend-$sanitizer.stdout" "$work/two-roots-$backend-$sanitizer.stderr" >&2; return 1
			fi
		done
		printf 'manual two-root deferred coroutine %s sanitizer passed on both backends\n' "$sanitizer"
	done
	printf 'manual borrowed coroutine defer checks: nested and multiple owner roots pass; pre-wait access, repeated/aliased waits, pooled handles and mutation of either root remain source-labelled on both backends\n'
}

check_manual_loop_defer_sanitizers() {
	local sanitizer backend executable rc timeout work="$TMP/manual-loop-defer-sanitizers" stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: manual loop defer sanitizers require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf '42\nmanual loop defers ok\n' > "$work/expected.stdout"
	printf 'manual loop defers stderr ok\n' > "$work/expected.stderr"
	for sanitizer in address undefined thread; do
		for backend in darwin-arm64 llvm; do
			executable="$work/$backend-$sanitizer"
			if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
				"$timeout" -k 10 120 "$MEHC" build "$DIR/manual_loop_defers.meh" \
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
				printf 'error: manual loop defer %s/%s output differs or exits %s\n' "$backend" "$sanitizer" "$rc" >&2
				diff -u "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" >&2 || true
				diff -u "$work/expected.stderr" "$work/$backend-$sanitizer.stderr" >&2 || true
				return 1
			fi
		done
		printf 'manual loop defer %s sanitizer passed on both backends\n' "$sanitizer"
	done
}

check_take_owned_loop_defer_sanitizers() {
	local label fixture work sanitizer backend executable rc timeout stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: take-owned loop defer sanitizers require timeout or gtimeout\n' >&2; return 1; }
	for label in defer_take_list_parameter_cells defer_take_map_parameter_cells defer_take_set_parameter_cells \
		defer_take_nullable_list_parameter_cells defer_take_nullable_map_parameter_cells defer_take_nullable_set_parameter_cells defer_take_channel_parameter_cells defer_take_buffer_parameter_cells defer_take_interface_parameter_cells \
		defer_take_nullable_interface_parameter_cells defer_take_class_parameter_cells defer_take_nullable_class_parameter_cells \
		defer_take_nullable_any_parameter_cells defer_take_function_parameter_cells defer_take_mutex_parameter_cells \
		defer_take_waitgroup_parameter_cells; do
		fixture="$DIR/$label.meh"
		work="$TMP/$label-sanitizers"
		mkdir -p "$work"
		if [[ "$label" == defer_take_mutex_parameter_cells ]]; then
			printf 'B\nA\ntake mutex loop defer ok\n' > "$work/expected.stdout"
			printf 'take mutex loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
		elif [[ "$label" == defer_take_waitgroup_parameter_cells ]]; then
			printf '2\n1\ntake waitgroup loop defer ok\n' > "$work/expected.stdout"
			printf 'take waitgroup loop defer stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' > "$work/expected.stderr"
		else
			printf '%s ok\n' "${label//_/ }" > "$work/expected.stdout"
			printf '%s stderr ok\nmeh leak report: 0 object(s) never freed (0 bytes total)\n' "${label//_/ }" > "$work/expected.stderr"
		fi
		for sanitizer in address undefined thread; do
			for backend in darwin-arm64 llvm; do
				executable="$work/$backend-$sanitizer"
				if ! driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-$sanitizer-cache" \
					"$timeout" -k 10 150 "$MEHC" build "$fixture" --force --runtime full \
					--stdlib "$stdlib" --static-runtime --static-stdlib "--sanitize=$sanitizer" \
					-o "$executable" > "$work/$backend-$sanitizer.build.log" 2>&1; then
					cat "$work/$backend-$sanitizer.build.log" >&2; return 1
				fi
				set +e
				MEH_LEAK=1 "$timeout" -k 10 30 "$executable" > "$work/$backend-$sanitizer.stdout" \
					2> "$work/$backend-$sanitizer.stderr"
				rc=$?
				set -e
				if [[ "$rc" != 0 ]] || ! cmp -s "$work/expected.stdout" "$work/$backend-$sanitizer.stdout" || \
					! cmp -s "$work/expected.stderr" "$work/$backend-$sanitizer.stderr"; then
					printf 'error: %s %s %s output, status or leak report differs\n' "$backend" "$label" "$sanitizer" >&2
					cat "$work/$backend-$sanitizer.stdout" "$work/$backend-$sanitizer.stderr" >&2; return 1
				fi
			done
			printf '%s %s sanitizer passed on both backends\n' "$label" "$sanitizer"
		done
	done
}

check_manual_deferred_free_errors() {
	local label backend fixture expected rc work="$TMP/manual-deferred-free-errors"
	mkdir -p "$work"
	for label in prior_free duplicate_free return_owner unrelated_leak branch_free forwarded_return borrowed_parameter_free group_duplicate_within_block group_same_owner_across_blocks group_ordinary_free_before_group group_return_group_owner group_branch_partial_free group_borrowed_parameter_mixed group_unrelated_owner_leak duplicate_transfer return_transferred_owner borrowed_transfer late_borrow_shadow registration_flow; do
		fixture="$DIR/manual_deferred_${label}_negative.meh"
		if [[ "$label" == forwarded_return ]]; then fixture="$DIR/manual_forwarded_return_leak_negative.meh"; fi
		case "$label" in
			unrelated_leak|group_unrelated_owner_leak) expected="owned value 'other' is not destroyed" ;;
			forwarded_return) expected="owned value 'owner' is not destroyed before manual return" ;;
			borrowed_parameter_free|group_borrowed_parameter_mixed|borrowed_transfer) expected="cannot transfer borrowed value 'value'" ;;
			late_borrow_shadow) expected="cannot consume 'owner' while it is borrowed" ;;
			registration_flow) expected="requires int64, got string" ;;
			*) expected="use of moved value 'owner'" ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				gtimeout -k 5 60 "$MEHC" build "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force -o "$work/$label-$backend" > "$work/$label-$backend.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 ]] && grep -Fq "$expected" "$work/$label-$backend.log" && \
				grep -Eq "$(basename "$fixture"):[0-9]+" "$work/$label-$backend.log" || { cat "$work/$label-$backend.log" >&2; return 1; }
		done
	done
	printf 'manual deferred free errors: moved, borrowed and undestroyed values retain source-labelled diagnostics on both backends\n'
}

check_managed_defer_cell_errors() {
	local label backend fixture expected output rc work="$TMP/managed-defer-cell-errors"
	mkdir -p "$work"
	for label in borrow_conflict branch_borrow self_cycle alias_cycle take borrowed_take explicit_move explicit_take branch_move borrow_move free branch_free double_free borrow_free borrowed_parameter_free callback_move callback_branch_move callback_free callback_borrow_free; do
		fixture="$DIR/defer_cell_$label.meh"
		if [[ "$label" == borrowed_parameter_free ]]; then fixture="$DIR/defer_borrowed_parameter_free.meh"; fi
		case "$label" in
			borrow_conflict|branch_borrow) expected='cannot mutate a value while it is borrowed' ;;
			self_cycle) expected='shared field cannot form a strong self-cycle' ;;
			alias_cycle) expected='shared assignment forms a statically known strong cycle' ;;
			take|explicit_move|explicit_take|branch_move) expected="use of moved value 'value'" ;;
			borrowed_take) expected="cannot consume 'owner' while it is borrowed" ;;
			borrow_move) expected="cannot consume 'value' while it is borrowed" ;;
			free|branch_free|double_free|callback_move|callback_branch_move|callback_free) expected="use of moved value 'owner'" ;;
			borrow_free|callback_borrow_free) expected="cannot destroy 'owner' while it is borrowed" ;;
			borrowed_parameter_free) expected="cannot transfer borrowed value 'owner'" ;;
		esac
		for backend in llvm darwin-arm64; do
			output="$work/$label-$backend.o"
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				gtimeout -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$output" ]] || ! grep -Fq "$expected" "$output.log" || ! grep -Fq "$fixture:" "$output.log"; then
				printf 'error: %s managed defer cell lost the %s diagnostic\n' "$backend" "$label" >&2
				cat "$output.log" >&2; return 1
			fi
		done
	done
	mkdir -p "$work/nil-valid" "$work/nil-unsafe"
	printf 'class NilCellBox { value:int64 }\nfn main() {\n\towner:NilCellBox = new NilCellBox\n\tfor i = 0; i < 1; i += 1 { defer { if owner != nil { println(owner.value) } } }\n}\n' > "$work/nil-valid/main.meh"
	printf 'class NilCellBox { value:int64 }\nfn main() {\n\towner:NilCellBox = nil\n\tfor i = 0; i < 1; i += 1 { defer println(owner.value) }\n}\n' > "$work/nil-unsafe/main.meh"
	for backend in llvm darwin-arm64; do
		for label in valid unsafe; do
			fixture="$work/nil-$label/main.meh"
			set +e
			driver_env MEH_BACKEND="${backend#darwin-arm64}" gtimeout -k 5 30 "$MEHC" check --nil "$fixture" --stdlib "$MEH_COMPILER_ROOT/stdlib" > "$work/nil-$label-$backend.log" 2>&1
			rc=$?
			set -e
			if [[ "$label" == valid && "$rc" != 0 ]] || [[ "$label" == unsafe && "$rc" != 1 ]]; then
				cat "$work/nil-$label-$backend.log" >&2; return 1
			fi
			if [[ "$label" == unsafe ]] && { ! grep -Fq 'possibly-nil struct NilCellBox requires a nil check' "$work/nil-$label-$backend.log" || ! grep -Fq "$fixture:" "$work/nil-$label-$backend.log"; }; then
				cat "$work/nil-$label-$backend.log" >&2; return 1
			fi
		done
	done
	printf 'managed defer cell check: borrow, shared-cycle and use-after-take diagnostics survive capture lowering\n'
}

check_scalar_defer_cell_eligibility() {
	local work="$TMP/scalar-defer-cell-eligibility" label fixture output backend rc timeout expected
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar defer cell checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'fn main() {\n\tx = 1\n\tfor i = 0; i < 1; i += 1 { defer println(x); if i == 0 { x:int64 = 20 } }\n\tx = 7\n}\n' > "$work/untyped-shadow.meh"
	printf 'fn main() {\n\tx = 1\n\tfor i = 0; i < 1; i += 1 { defer { x:int64 = x + 1; println(x) } }\n\tx = 7\n}\n' > "$work/deferred-initializer.meh"
	printf 'fn main() {\n\tx:int64 = 1\n\tcallback = fn () int64 { ret x }\n\tfor i = 0; i < 2; i += 1 { defer println(x) }\n\tx = 7\n\tif callback() != 1 { exit(2) }\n}\n' > "$work/source-lambda.meh"
	printf 'fn worker() {}\nfn main() {\n\tvalue:int64 = co worker()\n\tfor i = 0; i < 1; i += 1 { defer println(value) }\n\twait(value)\n}\n' > "$work/coroutine-handle.meh"
	printf '7\n' > "$work/untyped-shadow.stdout"
	printf '8\n' > "$work/deferred-initializer.stdout"
	printf '7\n7\n' > "$work/source-lambda.stdout"
	: > "$work/empty.stderr"
	check_marked_output untyped_shadow_defer "$work/untyped-shadow.meh" no "" "$work/untyped-shadow.stdout" "$work/empty.stderr" yes
	check_marked_output deferred_initializer_defer "$work/deferred-initializer.meh" no "" "$work/deferred-initializer.stdout" "$work/empty.stderr" yes
	check_marked_output source_lambda_scalar_defer "$work/source-lambda.meh" no "" "$work/source-lambda.stdout" "$work/empty.stderr" yes
	for label in coroutine-handle; do
		fixture="$work/$label.meh"; output="$work/$label.o"
		set +e
		MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-cache" \
			"$timeout" -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
		rc=$?
		set -e
		if [[ "$rc" != 1 || -e "$output" ]] || ! grep -Fq 'ordinary loop defer requires a coroutine handle declared in its loop body' "$output.log" || ! grep -Fq "$fixture:" "$output.log"; then
			printf 'error: scalar defer cell lowering accepted an unsupported %s binding\n' "$label" >&2
			cat "$output.log" >&2; return 1
		fi
	done
	printf 'fn main() {\n\tvalue:bool = 1\n\tfor i = 0; i < 1; i += 1 { defer println(value) }\n}\n' > "$work/bad-bool.meh"
	printf 'fn main() {\n\tvalue:int8 = 128\n\tfor i = 0; i < 1; i += 1 { defer println(value) }\n}\n' > "$work/narrow-range.meh"
	printf 'fn main() {\n\tvalue:uint8 = uint8(1)\n\tfor i = 0; i < 1; i += 1 { defer println(value) }\n\tvalue = int8(-1)\n}\n' > "$work/mixed-integer.meh"
	for label in bad-bool narrow-range mixed-integer; do
		fixture="$work/$label.meh"
		for backend in darwin-arm64 llvm; do
			output="$work/$label-$backend.o"
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				"$timeout" -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$output" ]] || ! grep -Fq 'cannot assign' "$output.log" || ! grep -Fq "$fixture:" "$output.log"; then
				printf 'error: %s scalar defer cell erased the %s type diagnostic\n' "$backend" "$label" >&2
				cat "$output.log" >&2; return 1
			fi
		done
	done
	printf 'fn worker() {}\nfn main() {\n\tfor i = 0; i < 1; i += 1 {\n\t\thandle:int64 = co worker()\n\t\tdefer println(handle)\n\t\twait(handle)\n\t\twait(handle)\n\t}\n}\n' > "$work/double-wait.meh"
	printf 'class Item { value:int64 }\nfn worker(item:borrow[Item]) { println(item.value) }\nfn main() {\n\towner = new Item\n\tfor i = 0; i < 1; i += 1 {\n\t\thandle:int64 = co worker(owner)\n\t\tdefer println(handle)\n\t\towner = new Item\n\t\twait(handle)\n\t}\n}\n' > "$work/borrowed-owner.meh"
	for label in double-wait borrowed-owner; do
		fixture="$work/$label.meh"
		expected="coroutine handle 'handle' has already been completed"
		if [[ "$label" == borrowed-owner ]]; then expected='cannot mutate a value while it is borrowed'; fi
		for backend in darwin-arm64 llvm; do
			output="$work/$label-$backend.o"
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				"$timeout" -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$output" ]] || ! grep -Fq "$expected" "$output.log" || ! grep -Fq "$fixture:" "$output.log"; then
				printf 'error: %s scalar defer cell erased the %s coroutine diagnostic\n' "$backend" "$label" >&2
				cat "$output.log" >&2; return 1
			fi
		done
	done
	printf 'fn main() {\n\tvalue:int64 = 1\n\tfor i = 0; i < 2; i += 1 { defer println(value) }\n\tvalue:int64 = 2\n}\n' > "$work/duplicate-typed.meh"
	printf 'fn main() {\n\tif true { value = 1 } else { value = 2 }\n\tvalue:int64 = 3\n\tfor i = 0; i < 2; i += 1 { defer println(value) }\n}\n' > "$work/hoisted-typed.meh"
	for label in duplicate-typed hoisted-typed; do
		fixture="$work/$label.meh"
		for backend in darwin-arm64 llvm; do
			output="$work/$label-$backend.o"
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				"$timeout" -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$output" ]] || ! grep -Fq "cannot redeclare 'value' in the same scope" "$output.log" || ! grep -Fq "$fixture:" "$output.log"; then
				printf 'error: %s scalar defer cell erased the %s redeclaration diagnostic\n' "$backend" "$label" >&2
				cat "$output.log" >&2; return 1
			fi
		done
	done
	for label in __defer_cell_local __defer_cell_type; do
		fixture="$work/unknown-$label.meh"
		printf 'fn main() {\n\tlocal:int64 = 1\n\tfor i = 0; i < 2; i += 1 { defer println(local) }\n\tprintln(%s)\n}\n' "$label" > "$fixture"
		for backend in darwin-arm64 llvm; do
			output="$work/unknown-$label-$backend.o"
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unknown-$label-$backend-cache" \
				"$timeout" -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$output" ]] || ! grep -Fq "unknown variable '$label'" "$output.log" || ! grep -Fq "$fixture:4" "$output.log"; then
				printf 'error: %s scalar defer cell changed an unknown-name diagnostic\n' "$backend" >&2
				cat "$output.log" >&2; return 1
			fi
		done
	done
	printf 'scalar defer cell check: unsupported bindings and unknown source names retain prompt diagnostics\n'
}

check_defer_callback_context_errors() {
	local work="$TMP/defer-callback-context-errors" backend label expected fixture output rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: callback context checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf '@manual\n@mod manual_lambda_control\nclass Owned {}\n@auto\nfn sourceLambda() { callback = fn () { item = new Owned }; callback() }\nfn main() { sourceLambda() }\n' > "$work/manual-lambda.meh"
	printf '@unsafe\nfn sourceLambda() { callback = fn () { rawCpuRelax() }; callback() }\nfn main() { sourceLambda() }\n' > "$work/unsafe-lambda.meh"
	printf '@unsafe\n@unchecked\nfn sourceFunction() { for i = 0; i < 2; i += 1 { defer rawCpuRelax() } }\nfn main() {}\n' > "$work/unchecked-host.meh"
	for label in manual-lambda unsafe-lambda unchecked-host; do
		case "$label" in
			manual-lambda) expected="owned value 'item' is not destroyed in manual function" ;;
			unsafe-lambda) expected='raw memory operations require an unsafe function' ;;
			unchecked-host) expected='freestanding function directives are only available for none/arm64' ;;
		esac
		fixture="$work/$label.meh"
		for backend in darwin-arm64 llvm; do
			output="$work/$label-$backend.o"
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$label-$backend-cache" \
				"$timeout" -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$output" ]] || ! grep -Fq "$expected" "$output.log" || ! grep -Fq "$fixture:" "$output.log"; then
				printf 'error: %s callback context changed the %s diagnostic\n' "$backend" "$label" >&2
				cat "$output.log" >&2; return 1
			fi
		done
	done
	printf 'callback context check: ordinary lambdas retain defaults and hosted unchecked directives remain rejected\n'
}

check_defer_generated_names() {
	local work="$TMP/defer-generated-names" fixture backend output rc timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: defer name checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	local generated_name
	for generated_name in __defer_stack __defer_index __defer_callback; do
		fixture="$work/unknown-$generated_name.meh"
		printf 'fn note() {}\nfn main() int64 {\n\tfor i = 0; i < 2; i += 1 { defer note() }\n\tprintln(%s)\n\tret 0\n}\n' "$generated_name" > "$fixture"
		for backend in darwin-arm64 llvm; do
			output="$work/unknown-$generated_name-$backend.o"
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unknown-$generated_name-$backend-cache" \
				"$timeout" -k 5 30 "$MEHC" build "$fixture" -o "$output" --force > "$output.log" 2>&1
			rc=$?
			set -e
			if [[ "$rc" != 1 || -e "$output" ]] ||
				! grep -Fq "unknown variable '$generated_name'" "$output.log" || ! grep -Fq "$fixture:4" "$output.log"; then
				printf 'error: %s generated defer binding changed an unknown-name diagnostic\n' "$backend" >&2
				cat "$output.log" >&2; return 1
			fi
		done
	done
	printf 'defer name check: generated bindings preserve source-labelled unknown-name diagnostics\n'
}

check_marked_output() {
	local label="$1" backend executable rc suffix timeout build_cache compiler_hash leakcheck="${7:-no}" stdlib="${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}"
	local -a build_flags=(--force) backend_flags=(--force)
	if [[ "${4:-}" == source-runtime ]]; then build_flags+=(--stdlib "$stdlib" --static-runtime --static-stdlib); fi
	if [[ "$leakcheck" == yes ]]; then build_flags+=(--runtime full); fi
	if [[ "$leakcheck" == yes && "${4:-}" != source-runtime ]]; then build_flags+=(--stdlib "$stdlib" --static-runtime --static-stdlib); fi
	local fixture="${2:-$DIR/$label.meh}"
	local work="$TMP/$label" marker="${label//_/ }"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: marked output checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf '%s ok\n' "$marker" > "$work/expected.stdout"
	if [[ "${3:-yes}" == yes ]]; then printf '%s stderr ok\n' "$marker" > "$work/expected.stderr"; else : > "$work/expected.stderr"; fi
	if [[ -n "${5:-}" ]]; then cp "$5" "$work/expected.stdout"; fi
	if [[ -n "${6:-}" ]]; then cp "$6" "$work/expected.stderr"; fi
	if [[ "$leakcheck" == yes ]]; then printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' >> "$work/expected.stderr"; fi
	compiler_hash="$(shasum -a 256 "$MEHC" | awk '{print $1}')"
	for backend in darwin-arm64 llvm; do
		backend_flags=("${build_flags[@]}")
		if [[ "$backend" == darwin-arm64 && "${MEH_TEST_VERBOSE_DIRECT:-no}" == yes ]]; then backend_flags+=(-v); fi
		executable="$work/$backend"
		build_cache="$work/$backend-cache"
		# Rebuild each fixture while reusing unchanged source-runtime dependencies.
		if [[ "${4:-}" == source-runtime ]]; then
			build_cache="$TMP/source-runtime-$backend-cache"
		elif [[ "$leakcheck" == yes ]]; then
			build_cache="$TMP/leak-runtime-$backend-cache"
		fi
		{
			printf 'metadata compiler=%s sha256=%s backend=%s fixture=%s stdlib=%s tmp=%s build_flags=' \
				"$MEHC" "$compiler_hash" "$backend" "$fixture" "$stdlib" "$work"
			printf '%q ' "${backend_flags[@]}"
			printf '\n'
			# Leak checks apply to the generated program, not the compiler.
			driver_env MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$build_cache" \
				"$timeout" -k 10 60 "$MEHC" build "$fixture" "${backend_flags[@]}" -o "$executable"
		} > "$work/$backend.log" 2>&1 || {
			cat "$work/$backend.log" >&2; return 1;
		}
		set +e
		if [[ "$leakcheck" == yes ]]; then
			MEH_LEAK=1 "$timeout" -k 10 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		else
			"$timeout" -k 10 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		fi
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; printf 'error: %s %s returned %s\n' "$backend" "$label" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; printf 'error: %s %s %s differs\n' "$backend" "$label" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1
	done
	if [[ "$label" == string_accumulators ]]; then
		MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/assembly-cache" \
			"$timeout" 60 "$MEHC" build "$DIR/string_accumulators.meh" -o "$work/assembly.o" --force > "$work/assembly.log" 2>&1 || {
			cat "$work/assembly.log" >&2; return 1;
		}
		"$(tool llvm-nm)" -u "$work/assembly.o" > "$work/symbols"
		grep -Fq '_mehfn.strAppend' "$work/symbols" && grep -Fq '_mehfn.strRelease' "$work/symbols" || {
			cat "$work/symbols" >&2; printf 'error: private string accumulation helpers were not emitted\n' >&2; return 1;
		}
	fi
	printf 'marked output check: %s matches both backends\n' "$label"
}

check_ownership_builtins() {
	printf 'ownership builtins ok: 9 destructions\n' > "$TMP/ownership-builtins.expected"
	check_marked_output ownership_builtins "$DIR/ownership-builtins.meh" yes source-runtime "$TMP/ownership-builtins.expected"
	check_marked_output free_list "$DIR/free_list.meh" yes "" "" "" yes
}

check_synchronisation() {
	gtimeout -k 10 600 sh "$MEH_COMPILER_ROOT/tests/toolchain/darwin_arm64_synchronisation_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
}

check_string_accumulators() { check_marked_output string_accumulators; }
check_string_zero_values() { check_marked_output string_zero_values; }
check_string_local_lifetimes() {
	check_marked_output string_local_lifetimes
	check_string_memory string_local_memory
}
check_string_parameter_lifetimes() {
	check_marked_output string_parameter_lifetimes
	check_string_memory string_parameter_memory
}
check_string_temporary_lifetimes() {
	check_marked_output string_temporary_lifetimes
	check_string_memory string_temporary_memory
}
check_string_length_lifetimes() {
	check_marked_output string_length_lifetimes
	check_string_memory string_length_memory
}
check_string_operator_lifetimes() {
	check_string_memory string_operand_lifetimes "$DIR/string_operand_lifetimes.meh" no
	check_marked_output string_operator_lifetimes
	check_string_memory string_operator_memory
}
check_string_subscript_lifetimes() {
	check_marked_output string_subscript_lifetimes
	check_string_memory string_subscript_memory
}
check_c_string_temporaries() {
	check_marked_output c_string_temporaries
	check_string_memory c_string_memory
	check_string_memory c_string_tuple_memory
	local work="$TMP/c-native-failure" backend rc
	mkdir -p "$work/relative"
	cp "$DIR/c_string_temporaries/native.c" "$work/relative/native.c"
	sed 's|"c_string_temporaries/native.c"|"native.c"|' "$DIR/c_string_temporaries.meh" > "$work/relative/main.meh"
	for backend in darwin-arm64 llvm; do
		if ! (cd "$work/relative"; MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-relative-cache" \
			gtimeout 60 "$MEHC" build main.meh --stdlib "$MEH_COMPILER_ROOT/stdlib" -o "$work/$backend-relative" --force) > "$work/$backend-relative.log" 2>&1; then
			cat "$work/$backend-relative.log" >&2; return 1
		fi
		gtimeout 10 "$work/$backend-relative" > "$work/$backend-relative.stdout" 2> "$work/$backend-relative.stderr"
		cmp -s "$TMP/c_string_temporaries/expected.stdout" "$work/$backend-relative.stdout" || return 1
		cmp -s "$TMP/c_string_temporaries/expected.stderr" "$work/$backend-relative.stderr" || return 1
	done
	printf '@impl c broken "bad.c"\nextern fn broken() int64\nfn main() int64 { ret broken() }\n' > "$work/main.meh"
	printf '#error native compile failure\n' > "$work/bad.c"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			gtimeout 60 "$MEHC" build "$work/main.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		[[ "$rc" != 0 && "$rc" != 124 ]] || { cat "$work/$backend.log" >&2; return 1; }
		grep -Fq 'bad.c' "$work/$backend.log" && grep -Fq 'native compile failure' "$work/$backend.log" || { cat "$work/$backend.log" >&2; return 1; }
		if grep -Fq 'link failed' "$work/$backend.log"; then cat "$work/$backend.log" >&2; return 1; fi
	done
	printf 'native source check: C compilation failures are reported before linking\n'
}
check_string_memory() {
	local label="$1"
	check_marked_output "$@"
	if [[ "${7:-no}" == yes ]]; then MEH_LEAK=1 check_built_memory "$label"
	else check_built_memory "$label"; fi
}
# Worker-count checks can reuse the binaries built by check_string_memory.
check_built_memory() {
	local label="$1"
	local backend rc peak suffix timeout work="$TMP/$label"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	for backend in darwin-arm64 llvm; do
		set +e
		"$timeout" -k 10 10 /usr/bin/time -l sh -c 'exec "$1" > "$2" 2> "$3"' sh \
			"$work/$backend" "$work/$backend.memory.stdout" "$work/$backend.memory.stderr" \
			2> "$work/$backend.memory.log"
		rc=$?
		set -e
		if [[ "$rc" != 0 ]] && grep -Fq 'sysctl kern.clockrate: Operation not permitted' "$work/$backend.memory.log"; then
			"$timeout" -k 10 10 "$work/$backend" > "$work/$backend.memory.stdout" 2> "$work/$backend.memory.stderr" || return 1
			for suffix in stdout stderr; do
				cmp -s "$work/expected.$suffix" "$work/$backend.memory.$suffix" || return 1
			done
			printf 'string memory check: %s %s peak unavailable for the current user; output check passed\n' "$label" "$backend"
			continue
		fi
		[[ "$rc" == 0 ]] || { cat "$work/$backend.memory.log" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.memory.$suffix" || return 1
		done
		peak="$(awk '/maximum resident set size/ { print $1 }' "$work/$backend.memory.log")"
		[[ "$peak" =~ ^[0-9]+$ && "$peak" -le 33554432 ]] || {
			cat "$work/$backend.memory.log" >&2
			printf 'error: %s %s exceeded the 32 MiB ceiling\n' "$backend" "$label" >&2; return 1
		}
		printf 'string memory check: %s %s peak %s bytes\n' "$label" "$backend" "$peak"
	done
}
check_format_temporary_memory() {
	check_string_memory format_temporary_memory "$DIR/format_temporary_memory.meh" no source-runtime
	check_string_memory format_collection_memory "$DIR/format_collection_memory.meh" no source-runtime
}
check_string_field_ownership() {
	check_string_memory error_local_lifetimes "$DIR/error_local_lifetimes.meh" no
	check_marked_output string_field_ownership
	local work="$TMP/string-copy-runtime" backend timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/main.meh" <<'MEH'
fn main() int64 {
	root:string
	copy = root
	ret 0
}
MEH
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$work/main.meh" -o "$work/$backend" --force > "$work/$backend.log" 2>&1 || {
			cat "$work/$backend.log" >&2; return 1;
		}
		set +e
		"$timeout" 10 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		[[ "$rc" == 0 && ! -s "$work/$backend.stdout" && ! -s "$work/$backend.stderr" ]] || {
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2; printf 'error: %s string-copy-only program failed\n' "$backend" >&2; return 1;
		}
	done
	check_verbose_direct "$work/main.meh" 0 string-copy-runtime 60
	printf 'minimal string copy check: runtime resolution and execution match both backends\n'
}
check_constructor_interfaces() {
	check_marked_output constructor_interfaces
	check_string_memory constructor_any_arguments "$DIR/constructor_any_arguments.meh" no
	check_marked_output fallible_constructors
	check_string_memory fallible_constructor_memory
	check_marked_output constructor_channel_records "$DIR/constructor_channel_records.meh" no no "" "" yes
	local work="$TMP/constructor-rejection" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/main.meh" <<'MEH'
struct UnsupportedField { value:[]chan[chan[int64]] }
class UnsupportedConstructor { field:UnsupportedField; fn init() error { ret nil } }
fn ignored() { box,problem = new UnsupportedConstructor }
fn main() { ignored() }
MEH
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/reject-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/main.meh" -o "$work/rejected.o" --force > "$work/rejected.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/rejected.o" ]]; then cat "$work/rejected.log" >&2; return 1; fi
	sed 's/fn main() { ignored() }/fn main() { println("unused constructor") }/' "$work/main.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1
	}
	printf 'constructor check: channel-bearing records pass construction; nested-channel collections compile through fallible construction; unused constructors do not block compilation\n'
}
check_class_destruction() {
	check_marked_output class_destruction
	check_marked_output collection_field_lifetimes
	check_string_memory collection_field_memory
	gtimeout -k 10 600 sh "$MEH_COMPILER_ROOT/tests/toolchain/nested_channel_collections_test.sh" "$MEHC" "$MEH_COMPILER_ROOT/stdlib"
}
check_collection_local_lifetimes() {
	check_marked_output collection_local_lifetimes
	check_string_memory collection_local_memory
}
check_nested_collection_lifetimes() {
	check_marked_output nested_collection_lifetimes
	check_string_memory nested_collection_memory
}
check_class_field_lifetimes() {
	check_marked_output class_field_lifetimes
	check_string_memory class_field_memory
}
check_class_collection_lifetimes() {
	check_marked_output class_collection_lifetimes
	check_string_memory class_collection_memory
}
check_sets() {
	check_marked_output set_operations
	check_marked_output set_literals
	check_string_memory set_memory
	local work="$TMP/set-rejection" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/main.meh" <<'MEH'
fn main() int64 {
	unused = 0
	unsupported = new(set[chan[int64]])
	ret unused
}
MEH
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/cache" \
		"$timeout" 60 "$MEHC" build "$work/main.meh" -o "$work/rejected.o" --force > "$work/build.log" 2>&1
	rc=$?
	set -e
	[[ "$rc" != 0 && "$rc" != 124 && ! -e "$work/rejected.o" ]] && \
		grep -Fq 'set element type chan is not hashable' "$work/build.log" && \
		grep -Fq "$work/main.meh:3" "$work/build.log" || {
		cat "$work/build.log" >&2; printf 'error: unsupported set element lacks a prompt source diagnostic\n' >&2; return 1;
	}
	printf 'set validation check: non-hashable elements are source-labelled\n'
}
check_set_iteration() {
	check_marked_output set_iteration
	check_marked_output float_local_assignments
	check_string_memory set_iteration_memory
	check_string_memory collection_loop_sources "$DIR/collection_loop_sources.meh" yes source-runtime
}
check_set_errors() {
	check_marked_output set_error_keys
	check_string_memory set_error_memory
}
check_interface_value_matches() {
	check_marked_output interface_value_match
	check_marked_output interface_type_match_without_binding "$DIR/interface_type_match_without_binding.meh" yes "" "" "" yes
	check_string_memory interface_value_match_memory
	local work="$TMP/interface-match-rejection" timeout rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/unsupported.meh" <<'EOF'
interface Named { fn Label() string }
class Unsupported
{
	channel:[]chan[chan[int64]]
	fn Label() string { ret "unsupported" }
}
fn ignored(value:Named)
{
	match value
	{
		Unsupported(item): println(item.Label())
		default: println("default")
	}
}
fn main() { ignored(new Unsupported()) }
EOF
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/reject-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/rejected.o" --force > "$work/rejected.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/rejected.o" ]]; then cat "$work/rejected.log" >&2; return 1; fi
	sed 's/fn main() { ignored(new Unsupported()) }/fn main() { println("unused match") }/' "$work/unsupported.meh" > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 60 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1
	}
	cat > "$work/multiple-bindings.meh" <<'EOF'
interface Named { fn Label() string }
class User { fn Label() string { ret "user" } }
fn main()
{
	value:Named = new User
	label = match value { User(first, second): "user"; ?: "other" }
	println(label)
}
EOF
	local line backend
	line="$(awk '/User\(first, second\)/ { print NR; exit }' "$work/multiple-bindings.meh")"
	for backend in darwin-arm64 llvm; do
		if MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/multiple-$backend-cache" \
			"$timeout" -k 5 60 "$MEHC" check "$work/multiple-bindings.meh" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
			> "$work/multiple-$backend.log" 2>&1; then
			printf 'error: %s accepted multiple interface type-pattern bindings\n' "$backend" >&2; return 1
		fi
		grep -Fq "$work/multiple-bindings.meh:$line:" "$work/multiple-$backend.log" && \
			grep -Fq 'interface type patterns allow at most one binding' "$work/multiple-$backend.log" || {
			cat "$work/multiple-$backend.log" >&2; return 1
		}
	done
	printf 'interface match check: zero/one type bindings pass, multiple bindings are source-labelled, unused matches do not block compilation\n'
}
check_channel_lists() {
	check_marked_output channel_lists "$DIR/channel-lists.meh" no source-runtime
}

check_buffered_channels() {
	check_marked_output buffered_channels
	check_string_memory channel_memory
	local work="$TMP/channel-record-acceptance" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/main.meh" <<'MEH'
struct ChannelRecord { channel:chan[int64] }
fn use() { c = new(chan[ChannelRecord], 1); free(c) }
fn main() { use() }
MEH
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/cache" \
		"$timeout" -k 10 60 "$MEHC" build "$work/main.meh" -o "$work/record.o" --force > "$work/build.log" 2>&1 || {
		cat "$work/build.log" >&2; return 1;
	}
	[[ -s "$work/record.o" ]] || { cat "$work/build.log" >&2; return 1; }
	printf 'channel record check: channel fields are supported in buffered-channel elements\n'
}
check_indexed_list_loops() {
	local work="$TMP/list-loop-nil-guard" timeout guard_count
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: list loop codegen checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	cat > "$work/main.meh" <<'MEH'
fn total(values:[]int64) int64
{
	sum:int64 = 0
	for value = values { sum += value }
	ret sum
}
fn main() int64
{
	missing:[]int64 = nil
	ret total(missing)
}
MEH
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/cache" LIBRARY_PATH="${LIBRARY_PATH:-$HOME/.local/meh/lib}" \
		"$timeout" 60 "$MEHC" build "$work/main.meh" -o "$work/direct.o" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force > "$work/build.log" 2>&1; then
		cat "$work/build.log" >&2; return 1
	fi
	"$OBJDUMP" -d "$work/direct.o" > "$work/direct.disassembly"
	guard_count="$(grep -Ec 'cbz[[:space:]]+x9,' "$work/direct.disassembly" || true)"
	[[ "$guard_count" == 1 ]] || {
		printf 'error: direct list iteration should emit one pre-loop nil check, got %s\n' "$guard_count" >&2
		cat "$work/direct.disassembly" >&2; return 1;
	}
	check_string_memory indexed_list_loops "$DIR/indexed_list_loops.meh" yes source-runtime
	check_verbose_direct "$DIR/indexed_list_loops.meh" 0 indexed-list-loops 60
	check_marked_output indexed_channel_record_loops "$DIR/indexed_channel_record_loops.meh" no source-runtime "" "" yes
	printf 'indexed list loop check: scalar, record and channel-bearing record elements match both backends\n'
}

check_string_loops() {
	local work="$TMP/string-loop-nil-guard" timeout guard_count
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: string loop codegen checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	cat > "$work/main.meh" <<'MEH'
fn total(text:string) int64
{
	sum:int64 = 0
	for rune = text { sum += rune }
	ret sum
}
fn main() int64
{
	missing:string = nil
	ret total(missing)
}
MEH
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/cache" LIBRARY_PATH="${LIBRARY_PATH:-$HOME/.local/meh/lib}" \
		"$timeout" 60 "$MEHC" build "$work/main.meh" -o "$work/direct.o" --stdlib "$MEH_COMPILER_ROOT/stdlib" --force > "$work/build.log" 2>&1; then
		cat "$work/build.log" >&2; return 1
	fi
	"$OBJDUMP" -d "$work/direct.o" > "$work/direct.disassembly"
	guard_count="$(grep -Ec 'cbz[[:space:]]+x0,' "$work/direct.disassembly" || true)"
	[[ "$guard_count" == 1 ]] || {
		printf 'error: direct string iteration should emit one pre-loop nil check, got %s\n' "$guard_count" >&2
		cat "$work/direct.disassembly" >&2; return 1;
	}
	check_string_memory string_loops "$DIR/string_loops.meh" yes source-runtime
	check_verbose_direct "$DIR/string_loops.meh" 0 string-loops 60
}
