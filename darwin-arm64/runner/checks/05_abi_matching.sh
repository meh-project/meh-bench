check_c_extern_basic_result() {
	local label="$1" record="$2" function="$3" fields="$4"
	local work="$TMP/$label-basic-result-$record" timeout rc source
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: %s basic-runtime check requires timeout or gtimeout\n' "$label" >&2; return 1; }
	mkdir -p "$work"
	cat > "$work/reached.meh" <<EOF
struct $record { $fields }
extern fn $function() $record
fn entry() int64 {
	value = $function()
	ret 0
}
EOF
	cat > "$work/unused.meh" <<EOF
struct $record { $fields }
extern fn $function() $record
fn entry() int64 { ret 0 }
EOF
	source="$work/reached.meh"
	set +e
	MEH_BACKEND= MEH_CACHE_DIR="$work/reached-cache" \
		"$timeout" -k 5 20 "$MEHC" emit-ir "$source" --freestanding -T none/arm64 --runtime basic -o "$work/reached.ll" --force \
		> "$work/reached.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/reached.ll" ]] ||
		! grep -Fq "cannot return large C record 'struct $record' in the basic freestanding runtime" "$work/reached.log" ||
		! grep -Fq "$source:4:" "$work/reached.log"; then
		cat "$work/reached.log" >&2; return 1
	fi
	MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" -k 5 20 "$MEHC" emit-ir "$work/unused.meh" --freestanding -T none/arm64 --runtime basic -o "$work/unused.ll" --force \
		> "$work/unused.log" 2>&1 || { cat "$work/unused.log" >&2; return 1; }
	[[ -s "$work/unused.ll" ]] || { cat "$work/unused.log" >&2; return 1; }
	printf '%s basic-runtime C result check: %s reached result is source-labelled; unused declaration is ignored\n' "$label" "$record"
}
check_c_extern_basic_supported_result() {
	local label="$1" record="$2" function="$3" fields="$4"
	local work="$TMP/$label-basic-supported-result-$record" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: %s basic-runtime check requires timeout or gtimeout\n' "$label" >&2; return 1; }
	mkdir -p "$work"
	cat > "$work/reached.meh" <<EOF
struct $record { $fields }
extern fn $function() $record
extern fn unused$function() $record
fn entry() int64 {
	value = $function()
	ret 0
}
EOF
	MEH_BACKEND= MEH_CACHE_DIR="$work/cache" \
		"$timeout" -k 5 20 "$MEHC" emit-ir "$work/reached.meh" --freestanding -T none/arm64 --runtime basic -o "$work/reached.ll" --force \
		> "$work/build.log" 2>&1 || { cat "$work/build.log" >&2; return 1; }
	[[ -s "$work/reached.ll" ]] || { cat "$work/build.log" >&2; return 1; }
	printf '%s basic-runtime C result check: reached supported %s and unused declaration emit IR\n' "$label" "$record"
}
check_c_extern_basic_hfa_result() {
	local work="$TMP/c-extern-mixed-records-basic-hfa" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: basic HFA result check requires timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	cat > "$work/reached.meh" <<'EOF'
struct HfaFour { a:float64; b:float64; c:float64; d:float64 }
extern fn cHfaFour() HfaFour
extern fn unusedHfaFour() HfaFour
fn entry() int64 {
	value = cHfaFour()
	ret int64(value.a)
}
EOF
	MEH_BACKEND= MEH_CACHE_DIR="$work/cache" \
		"$timeout" -k 5 20 "$MEHC" emit-ir "$work/reached.meh" --freestanding -T none/arm64 --runtime basic -o "$work/reached.ll" --force \
		> "$work/build.log" 2>&1 || { cat "$work/build.log" >&2; return 1; }
	[[ -s "$work/reached.ll" ]] || { cat "$work/build.log" >&2; return 1; }
	printf 'basic-runtime C HFA result check: reached four-float HFA and unused declaration emit IR\n'
}
check_c_extern_large_records() {
	local fixture="$DIR/c_extern_large_records/main.meh"
	check_marked_output C_extern_large_records "$DIR/c_extern_large_records/main.meh" yes source-runtime
	check_c_extern_full_runtime c-extern-large-records "$fixture" 'C extern large records ok' 'C extern large records stderr ok'
	check_c_extern_basic_result c-extern-large-records Big cBig 'a:int64; b:int64; c:int64'
}
check_c_extern_hfa() {
	local fixture="$DIR/c_extern_hfa/main.meh"
	check_marked_output C_extern_hfa "$fixture" yes source-runtime
	check_c_extern_full_runtime c-extern-hfa "$fixture" 'C extern hfa ok' 'C extern hfa stderr ok'
	check_verbose_direct "$fixture" 1 c-extern-hfa 60
}
check_c_extern_narrow_records() {
	local fixture="$DIR/c_extern_narrow_records/main.meh"
	check_marked_output C_extern_narrow_records "$fixture" yes source-runtime
	check_c_extern_full_runtime c-extern-narrow-records "$fixture" 'C extern narrow records ok' 'C extern narrow records stderr ok'
	check_c_extern_basic_result c-extern-narrow-records NarrowRecord cNarrow 'a:int8; b:uint16; c:int32'
	check_verbose_direct "$fixture" 1 c-extern-narrow-records 60
}
check_c_extern_mixed_records() {
	local fixture="$DIR/c_extern_mixed_records/main.meh"
	check_marked_output C_extern_mixed_records "$fixture" yes source-runtime
	check_c_extern_full_runtime c-extern-mixed-records "$fixture" 'C extern mixed records ok' 'C extern mixed records stderr ok'
	check_c_extern_basic_result c-extern-mixed-records MixedRecord cMixed 'integer:int64; fraction:float64; scale:float64'
	check_c_extern_basic_result c-extern-mixed-records LargeFloatRecord cFiveFloat 'a:float64; b:float64; c:float64; d:float64; e:float64'
	check_c_extern_basic_hfa_result
	check_verbose_direct "$fixture" 1 c-extern-mixed-records 60
}
check_c_extern_bool_records() {
	local fixture="$DIR/c_extern_bool_records/main.meh"
	check_marked_output C_extern_bool_records "$fixture" yes source-runtime
	check_c_extern_full_runtime c-extern-bool-records "$fixture" 'C extern bool records ok' 'C extern bool records stderr ok'
	check_c_extern_basic_result c-extern-bool-records BoolSeventeen cBoolSeventeen 'b0:bool; b1:bool; b2:bool; b3:bool; b4:bool; b5:bool; b6:bool; b7:bool; b8:bool; b9:bool; b10:bool; b11:bool; b12:bool; b13:bool; b14:bool; b15:bool; b16:bool'
	check_c_extern_basic_supported_result c-extern-bool-records BoolNine cBoolNine 'b0:bool; b1:bool; b2:bool; b3:bool; b4:bool; b5:bool; b6:bool; b7:bool; b8:bool'
	check_verbose_direct "$fixture" 1 c-extern-bool-records 60
}
check_c_externs() {
	local label fixture marker backend executable rc work="$TMP/c-externs" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: C extern checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'abcde\n' > "$work/metadata.txt"
	for label in c_externs native_stdlib; do
		fixture="$DIR/$label"
		marker='native stdlib'
		if [[ "$label" == c_externs ]]; then fixture="$fixture.meh"; marker='C externs'; fi
		printf '%s ok\n' "$marker" > "$work/expected.stdout"
		printf '%s stderr ok\n' "$marker" > "$work/expected.stderr"
		for backend in darwin-arm64 llvm; do
			executable="$work/$label-$backend"
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$label-$backend-cache" \
				"$timeout" 90 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$label-$backend.log" 2>&1 || {
				cat "$work/$label-$backend.log" >&2; return 1;
			}
			set +e
			env -u MEH_C_EXTERN_MISSING MEH_C_EXTERN_TEST='native value' "$timeout" 10 "$executable" "$work/metadata.txt" "$work/missing" > "$work/$label-$backend.stdout" 2> "$work/$label-$backend.stderr"
			rc=$?
			set -e
			printf '%s\n' "$rc" > "$work/$label-$backend.status"
			[[ "$rc" == 0 ]] || {
				cat "$work/$label-$backend.stdout" "$work/$label-$backend.stderr" >&2
				printf 'error: %s %s returned %s\n' "$backend" "$label" "$rc" >&2; return 1;
			}
			for suffix in stdout stderr; do
				cmp -s "$work/expected.$suffix" "$work/$label-$backend.$suffix" || {
					cat "$work/$label-$backend.stdout" "$work/$label-$backend.stderr" >&2
					printf 'error: %s %s %s differs\n' "$backend" "$label" "$suffix" >&2; return 1;
				}
			done
		done
		for suffix in stdout stderr status; do
			cmp -s "$work/$label-darwin-arm64.$suffix" "$work/$label-llvm.$suffix" || return 1
		done
	done
	printf 'interface View { fn read() int64 }\nextern fn unsupported(value:View) int64\nfn main() int64 { ret unsupported(nil) }\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then
		cat "$work/unsupported.log" >&2; return 1
	fi
	printf 'interface View { fn read() int64 }\nextern fn unsupported(value:View) int64\nfn main() int64 { ret 0 }\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 60 "$MEHC" build "$work/unused.meh" -o "$work/unused" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	"$timeout" 10 "$work/unused" > "$work/unused.stdout" 2> "$work/unused.stderr" || return 1
	[[ ! -s "$work/unused.stdout" && ! -s "$work/unused.stderr" ]] || return 1
	printf 'C extern check: string arguments/results, nil errors, metadata out-buffers, AES-GCM vectors and shared standard-library linking match both backends; named interface arguments compile and unused externs are ignored\n'
}

check_runtime_mappings() {
	local fixture="$DIR/runtime_mappings.meh" backend executable rc work="$TMP/runtime-mappings" timeout suffix expression name
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: runtime mapping checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'runtime mappings stderr ok\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$backend.log" 2>&1 || {
			cat "$work/$backend.log" >&2; return 1;
		}
		set +e
		"$timeout" 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { printf 'error: %s runtime mappings returned %s\n' "$backend" "$rc" >&2; return 1; }
		# Calendar values follow the host's /etc/localtime; compare every byte
		# against LLVM and require all six eight-component records and the marker.
		awk 'NR <= 48 && $0 !~ /^-?[0-9]+$/ { bad=1 } NR == 49 && $0 != "runtime mappings ok" { bad=1 } END { exit bad || NR != 49 }' "$work/$backend.stdout" || return 1
		cmp -s "$work/expected.stderr" "$work/$backend.stderr" || return 1
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1
	done
	for expression in 'SetLen(nil, 0)' 'components(0)'; do
		name="${expression%%(*}"
		printf '@dot os\nfn main() int64 { %s; ret 0 }\n' "$expression" > "$work/runtime-only-$name.meh"
		MEH_BACKEND= MEH_CACHE_DIR="$work/runtime-only-$name-cache" \
			"$timeout" 60 "$MEHC" build "$work/runtime-only-$name.meh" -o "$work/runtime-only-$name" --force > "$work/runtime-only-$name.log" 2>&1 || {
			cat "$work/runtime-only-$name.log" >&2; return 1;
		}
		"$timeout" 10 "$work/runtime-only-$name" > "$work/runtime-only-$name.stdout" 2> "$work/runtime-only-$name.stderr" || return 1
		[[ ! -s "$work/runtime-only-$name.stdout" && ! -s "$work/runtime-only-$name.stderr" ]] || return 1
	done
	for expression in 'SetLen()' 'SetLen(1, 1)' 'components()' 'components("invalid")'; do
		name="${expression%%(*}"
		printf '@dot os\nfn main() int64 {\n\t%s\n\tret 0\n}\n' "$expression" > "$work/unsupported.meh"
		for backend in darwin-arm64 llvm; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-$backend-cache" \
				"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported-$backend.log" 2>&1
			rc=$?
			set -e
			if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
				! grep -Fq "$name" "$work/unsupported-$backend.log" || ! grep -Fq "$work/unsupported.meh:3" "$work/unsupported-$backend.log"; then
				cat "$work/unsupported-$backend.log" >&2; return 1
			fi
		done
	done
	printf 'runtime mapping check: byte-length clamping, nil, aliases, fields, nested arguments, calendar components and runtime-only linking match LLVM; invalid calls are diagnosed\n'
}

check_exit() {
	local fixture="$DIR/exit.meh" backend executable rc mode expected work="$TMP/exit" timeout suffix expression
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: exit checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'before exit\nexit evaluated\n' > "$work/expected.stdout"
	printf 'exit stderr ok\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$backend.log" 2>&1 || {
			cat "$work/$backend.log" >&2; return 1;
		}
		for mode in 0 7 255 256 -1 narrow unsigned field loop method nested; do
			case "$mode" in
				0|256) expected=0 ;;
				255|-1|narrow|field) expected=255 ;;
				*) expected=7 ;;
			esac
			set +e
			"$timeout" 10 "$executable" "$mode" > "$work/$backend-$mode.stdout" 2> "$work/$backend-$mode.stderr"
			rc=$?
			set -e
			printf '%s\n' "$rc" > "$work/$backend-$mode.status"
			[[ "$rc" == "$expected" ]] || { printf 'error: %s exit %s returned %s, expected %s\n' "$backend" "$mode" "$rc" "$expected" >&2; return 1; }
			for suffix in stdout stderr; do
				cmp -s "$work/expected.$suffix" "$work/$backend-$mode.$suffix" || {
					printf 'error: %s exit %s %s differs\n' "$backend" "$mode" "$suffix" >&2; return 1;
				}
			done
		done
	done
	for mode in 0 7 255 256 -1 narrow unsigned field loop method nested; do
		for suffix in stdout stderr status; do
			cmp -s "$work/darwin-arm64-$mode.$suffix" "$work/llvm-$mode.$suffix" || return 1
		done
	done
	printf 'fn main() int64 { exit(7); ret 0 }\n' > "$work/runtime-only.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/runtime-only-cache" \
		"$timeout" 60 "$MEHC" build "$work/runtime-only.meh" -o "$work/runtime-only" --force > "$work/runtime-only.log" 2>&1 || {
		cat "$work/runtime-only.log" >&2; return 1;
	}
	set +e
	"$timeout" 10 "$work/runtime-only" > "$work/runtime-only.stdout" 2> "$work/runtime-only.stderr"
	rc=$?
	set -e
	[[ "$rc" == 7 && ! -s "$work/runtime-only.stdout" && ! -s "$work/runtime-only.stderr" ]] || return 1
	for expression in 'exit()' 'exit(1, 2)' 'exit("invalid")'; do
		printf 'fn main() int64\n{\n\t%s\n\tret 0\n}\n' "$expression" > "$work/unsupported.meh"
		for backend in darwin-arm64 llvm; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-$backend-cache" \
				"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported-$backend.log" 2>&1
			rc=$?
			set -e
			if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
				! grep -Fq 'exit' "$work/unsupported-$backend.log" || ! grep -Fq "$work/unsupported.meh:3" "$work/unsupported-$backend.log"; then
				cat "$work/unsupported-$backend.log" >&2; return 1
			fi
		done
	done
	printf 'fn main() int64\n{\n\texit(1.5)\n\tret 0\n}\n' > "$work/unsupported-float.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-float-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported-float.meh" -o "$work/unsupported-float.o" --force > "$work/unsupported-float.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported-float.o" ]] ||
		! grep -Fq "call to 'exit' has an incompatible argument" "$work/unsupported-float.log" || ! grep -Fq "$work/unsupported-float.meh:3" "$work/unsupported-float.log"; then
		cat "$work/unsupported-float.log" >&2; return 1
	fi
	printf 'exit check: process statuses, single evaluation, narrow/unsigned codes, fields, loops, methods and immediate termination match both backends; invalid calls are diagnosed\n'
}

check_special_floats() {
	local fixture="$DIR/special_floats.meh" backend executable rc work="$TMP/special-floats" timeout suffix expression name
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: special float checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'special floats ok\n' > "$work/expected.stdout"
	printf 'special floats stderr ok\n' > "$work/expected.stderr"
	for backend in darwin-arm64 llvm; do
		executable="$work/$backend"
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$backend.log" 2>&1 || {
			cat "$work/$backend.log" >&2; return 1;
		}
		set +e
		"$timeout" 10 "$executable" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		rc=$?
		set -e
		printf '%s\n' "$rc" > "$work/$backend.status"
		[[ "$rc" == 0 ]] || { printf 'error: %s special floats returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s special floats %s differs\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1
	done
	for expression in 'inf()' 'inf(1.5)' 'nan(1)'; do
		name="${expression%%(*}"
		printf 'fn main() int64\n{\n\tvalue = %s\n\tret 0\n}\n' "$expression" > "$work/unsupported.meh"
		for backend in darwin-arm64 llvm; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-$backend-cache" \
				"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported-$backend.log" 2>&1
			rc=$?
			set -e
			if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
				! grep -Fq "$name" "$work/unsupported-$backend.log" || ! grep -Fq "$work/unsupported.meh:3" "$work/unsupported-$backend.log"; then
				cat "$work/unsupported-$backend.log" >&2; return 1
			fi
		done
	done
	printf 'special float check: signed infinities, NaN comparisons, nested calls, fields, returns and discarded calls match both backends; invalid calls are diagnosed\n'
}

check_argv() {
	local fixture label marker backend executable rc mode work="$TMP/argv" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: argv checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	for label in argv argv_shadow; do
		fixture="$DIR/$label.meh"
		marker="${label//_/ }"
		printf '%s ok\n' "$marker" > "$work/expected.stdout"
		printf '%s stderr ok\n' "$marker" > "$work/expected.stderr"
		for backend in darwin-arm64 llvm; do
			executable="$work/$label-$backend"
			if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$label-$backend-cache" \
				"$timeout" 60 "$MEHC" build "$fixture" -o "$executable" --force > "$work/$label-$backend.build.log" 2>&1; then
				cat "$work/$label-$backend.build.log" >&2; return 1
			fi
			for mode in empty arguments; do
				set +e
				if [[ "$mode" == arguments ]]; then
					MEH_ARGV_TEST='env value' "$timeout" 10 "$executable" alpha '' 'two words' 'snow-☃' > "$work/$backend-$mode.stdout" 2> "$work/$backend-$mode.stderr"
				else
					MEH_ARGV_TEST='env value' "$timeout" 10 "$executable" > "$work/$backend-$mode.stdout" 2> "$work/$backend-$mode.stderr"
				fi
				rc=$?
				set -e
				printf '%s\n' "$rc" > "$work/$backend-$mode.status"
				[[ "$rc" == 0 ]] || { printf 'error: %s %s %s returned %s\n' "$backend" "$label" "$mode" "$rc" >&2; return 1; }
				for suffix in stdout stderr; do
					cmp -s "$work/expected.$suffix" "$work/$backend-$mode.$suffix" || {
						printf 'error: %s %s %s %s differs from expected bytes\n' "$backend" "$label" "$mode" "$suffix" >&2; return 1;
					}
				done
			done
		done
		for mode in empty arguments; do
			for suffix in stdout stderr status; do
				cmp -s "$work/darwin-arm64-$mode.$suffix" "$work/llvm-$mode.$suffix" || return 1
			done
		done
	done
	printf 'fn main() int64 { ret len(argv) }\n' > "$work/runtime-only.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/runtime-only-cache" \
		"$timeout" 60 "$MEHC" build "$work/runtime-only.meh" -o "$work/runtime-only" --force > "$work/runtime-only.log" 2>&1 || {
		cat "$work/runtime-only.log" >&2; return 1;
	}
	"$timeout" 10 "$work/runtime-only" > "$work/runtime-only.stdout" 2> "$work/runtime-only.stderr" || return 1
	[[ ! -s "$work/runtime-only.stdout" && ! -s "$work/runtime-only.stderr" ]] || return 1
	printf '@inc os\nfn main() int64 { value, present = os.Getenv("MEH_ARGV_TEST"); if !present or value != "env value" { ret 1 }; println("environment ok"); ret 0 }\n' > "$work/environment-only.meh"
	printf 'environment ok\n' > "$work/environment-only.expected"
	for backend in darwin-arm64 llvm; do
		MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/environment-only-$backend-cache" \
			"$timeout" 60 "$MEHC" build "$work/environment-only.meh" -o "$work/environment-only-$backend" --force > "$work/environment-only-$backend.log" 2>&1 || {
			cat "$work/environment-only-$backend.log" >&2; return 1;
		}
		MEH_ARGV_TEST='env value' "$timeout" 10 "$work/environment-only-$backend" > "$work/environment-only-$backend.stdout" 2> "$work/environment-only-$backend.stderr" || return 1
		cmp -s "$work/environment-only.expected" "$work/environment-only-$backend.stdout" || return 1
		[[ ! -s "$work/environment-only-$backend.stderr" ]] || return 1
	done
	printf 'argv check: empty, spaced and Unicode arguments, fresh reads, local/global shadowing, fields, iteration and startup environment match both backends\n'
}

check_mixed_integer_operations() {
	local label="$1" operator="$2"
	local fixture="$DIR/mixed_$label.meh" backend executable rc work="$TMP/mixed-$label" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: mixed %s checks require timeout or gtimeout\n' "$label" >&2; return 1; }
	mkdir -p "$work"
	printf 'mixed %s ok\n' "$label" > "$work/expected.stdout"
	printf 'mixed %s stderr ok\n' "$label" > "$work/expected.stderr"
	printf 'fn main() int64 {\n\tvalue = 1.5\n\tret int64(value %s uint64(1))\n}\n' "$operator" > "$work/unsupported.meh"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s mixed %s fixture returned %s\n' "$backend" "$label" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s mixed %s %s differs from expected bytes\n' "$backend" "$label" "$suffix" >&2; return 1;
			}
		done
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-unsupported-cache" \
			"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/$backend-unsupported.o" --force > "$work/$backend-unsupported.log" 2>&1
		rc=$?
		set -e
		if (( rc == 0 || rc == 124 )) || [[ -e "$work/$backend-unsupported.o" ]] ||
			! grep -Fq 'bitwise operators require integer operands' "$work/$backend-unsupported.log" ||
			! grep -Fq "$work/unsupported.meh:3" "$work/$backend-unsupported.log"; then
			cat "$work/$backend-unsupported.log" >&2; return 1
		fi
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for mixed %s (%s)\n' "$label" "$suffix" >&2; return 1;
		}
	done
	printf 'mixed %s check: left operand types, signedness, fields, nested calls, pairs and bit positions match both backends\n' "$label"
}

check_mixed_shifts() { check_mixed_integer_operations shifts '<<'; }
check_mixed_bitwise() { check_mixed_integer_operations bitwise '&'; }

check_ctz64() {
	local fixture="$DIR/ctz64.meh" backend executable rc work="$TMP/ctz64" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: ctz64 checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'ctz64 ok\n' > "$work/expected.stdout"
	printf 'ctz64 stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s ctz64 fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s ctz64 %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for ctz64 (%s)\n' "$suffix" >&2; return 1;
		}
	done
	"$OBJDUMP" -d "$work/darwin-arm64" > "$work/direct.disassembly"
	for instruction in 'rbit.*x0, x0' 'clz.*x0, x0'; do
		grep -Eq "$instruction" "$work/direct.disassembly" || {
			printf 'error: direct ctz64 disassembly lacks %s\n' "$instruction" >&2; return 1;
		}
	done
	printf '@unsafe\nfn main() int64 {\n\tret rawCtz64(1.5)\n}\n' > "$work/float.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/float-cache" \
		"$timeout" 60 "$MEHC" build "$work/float.meh" -o "$work/float.o" --force > "$work/float.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/float.o" ]] ||
		! grep -Fq 'requires an integer rawCtz64 argument' "$work/float.log" ||
		! grep -Fq "$work/float.meh:3" "$work/float.log"; then
		printf 'error: floating ctz64 argument failed without a prompt source-labelled diagnostic\n' >&2
		cat "$work/float.log" >&2; return 1
	fi
	printf '@unsafe\nfn unused() int64 { ret rawCtz64(1.5) }\nfn main() int64 { ret 0 }\n' > "$work/unused.meh"
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unused-cache" \
		"$timeout" 60 "$MEHC" build "$work/unused.meh" -o "$work/unused.o" --force > "$work/unused.log" 2>&1 || {
		cat "$work/unused.log" >&2; return 1;
	}
	printf '@unsafe\nfn main() int64 {\n\tret rawCtz64()\n}\n' > "$work/arity.meh"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-arity-cache" \
			"$timeout" 60 "$MEHC" build "$work/arity.meh" -o "$work/$backend-arity.o" --force > "$work/$backend-arity.log" 2>&1
		rc=$?
		set -e
		if (( rc == 0 || rc == 124 )) || [[ -e "$work/$backend-arity.o" ]] ||
			! grep -Fq 'rawCtz64() accepts one value' "$work/$backend-arity.log" ||
			! grep -Fq "$work/arity.meh:3" "$work/$backend-arity.log"; then
			cat "$work/$backend-arity.log" >&2; return 1
		fi
	done
	printf 'ctz64 check: zero, all bit positions, narrow integers, nested calls, pairs and loops match both backends; unsupported calls are diagnosed\n'
}

check_map_globals() {
	local fixture="$DIR/map_globals/main.meh" backend executable rc work="$TMP/map-globals" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: map global checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'map globals ok\n' > "$work/expected.stdout"
	printf 'map globals stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s map global fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s map global %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for map globals (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'mut Unsupported:map[string]chan[chan[int64]]\nfn main() int64 {\n\tret len(Unsupported)\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	printf 'map global check: default values, reassignment, aliases, mutation, iteration and imported storage match both backends; nested channel map globals compile\n'
}

check_numeric_strings() {
	local fixture="$DIR/numeric_strings.meh" backend executable rc work="$TMP/numeric-strings" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: numeric string checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'numeric strings ok\n' > "$work/expected.stdout"
	printf 'numeric strings stderr ok\n' > "$work/expected.stderr"
	printf 'fn main() int64 { ret int("0") }\n' > "$work/runtime-only.meh"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s numeric string fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s numeric string %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-runtime-cache" \
			"$timeout" 60 "$MEHC" build "$work/runtime-only.meh" -o "$work/$backend-runtime" --force > "$work/$backend-runtime.build.log" 2>&1; then
			cat "$work/$backend-runtime.build.log" >&2; return 1
		fi
		"$timeout" 10 "$work/$backend-runtime" > "$work/$backend-runtime.stdout" 2> "$work/$backend-runtime.stderr" || return 1
		[[ ! -s "$work/$backend-runtime.stdout" && ! -s "$work/$backend-runtime.stderr" ]] || {
			printf 'error: %s standalone numeric conversion wrote unexpected output\n' "$backend" >&2; return 1;
		}
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for numeric strings (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn main() { value:float32 = float32("1.5"); if value != 1.5 { exit(1) } }\n' > "$work/float32.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/float32-cache" \
		"$timeout" 60 "$MEHC" build "$work/float32.meh" -o "$work/float32" --force > "$work/float32.log" 2>&1 || { cat "$work/float32.log" >&2; return 1; }
	"$timeout" 10 "$work/float32" > "$work/float32.stdout" 2> "$work/float32.stderr" || return 1
	[[ ! -s "$work/float32.stdout" && ! -s "$work/float32.stderr" ]] || return 1
	printf 'numeric string check: signed/unsigned widths, overflow, invalid input, floats, borrowed strings and nested arguments match both backends\n'
}

check_list_loop_scopes() {
	local fixture="$DIR/list_loop_scopes.meh" backend executable rc work="$TMP/list-loop-scopes" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: list loop scope checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'list loop scopes ok\n' > "$work/expected.stdout"
	printf 'list loop scopes stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s list loop scope fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s list loop scope %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for list loop scopes (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn main() int64 {\n\tvalues = [1]\n\tfor value = values {\n\t\tunsupported:[]chan[chan[int64]] = nil\n\t}\n\tret 0\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	printf 'list loop scope check: sibling types, nested shadowing, collection bindings, loop control and member dispatch match both backends\n'
}

check_branch_scopes() {
	local fixture="$DIR/branch_scopes.meh" backend executable rc work="$TMP/branch_scopes" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: branch scope checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'branch scopes ok\n' > "$work/expected.stdout"
	printf 'branch scopes stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s branch scope fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s branch scope %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for branch_scopes (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'fn main() int64 {\n\tif true {\n\t\tunsupported:[]chan[chan[int64]] = nil\n\t}\n\tret 0\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc != 0 )) || [[ ! -s "$work/unsupported.o" ]]; then cat "$work/unsupported.log" >&2; return 1; fi
	printf 'branch scope check: sibling and nested locals, shared branch declarations, method reachability, outer assignments and deferred cleanup match both backends\n'
}

check_boolean_strings() {
	local fixture="$DIR/boolean_strings.meh" backend executable rc work="$TMP/boolean_strings" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: boolean string checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'true false\n' > "$work/expected.stdout"
	printf 'true:false\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s boolean string fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s boolean string %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for boolean_strings (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'boolean string check: literal and computed booleans, fields, nested arguments and once-only evaluation match both backends\n'
}

check_boolean_conversions() {
	local fixture="$DIR/boolean_conversions.meh" backend executable rc work="$TMP/boolean-conversions" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: boolean conversion checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'boolean conversions ok\n' > "$work/expected.stdout"
	printf 'boolean conversions stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s boolean conversions returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s boolean conversion %s differs\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1
	done
	printf 'boolean conversion check: integer widths, float64, fields, methods, nested arguments and loops match both backends; unused unsupported code is ignored\n'
}

check_result_match() {
	local fixture="$DIR/result_match.meh" backend executable rc work="$TMP/result_match" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: result match checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'result match ok\n' > "$work/expected.stdout"
	printf 'result match stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s result match fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s result match %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for result_match (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'result match check: direct, class and interface calls, scoped bindings, nested matches, loop control and early returns match both backends\n'
}

check_float_result_match() {
	check_string_memory float_result_match "$DIR/float_result_match.meh" no source-runtime
	check_verbose_direct "$DIR/float_result_match.meh" 0 float-result-match 60
}

check_result_match_errors() {
	check_string_memory result_match_errors "$DIR/result_match_errors.meh" no source-runtime
	check_verbose_direct "$DIR/result_match_errors.meh" 0 result-match-errors 60
}

check_match_expression_errors() {
	check_string_memory match_expression_errors "$DIR/match_expression_errors.meh" no source-runtime
	check_verbose_direct "$DIR/match_expression_errors.meh" 0 match-expression-errors 60
}

check_result_match_payloads() {
	check_string_memory result_match_payloads "$DIR/result_match_payloads.meh" no source-runtime
	check_verbose_direct "$DIR/result_match_payloads.meh" 0 result-match-payloads 60
}

check_result_match_interfaces() {
	check_string_memory result_match_interfaces "$DIR/result_match_interfaces.meh" no source-runtime
	check_verbose_direct "$DIR/result_match_interfaces.meh" 0 result-match-interfaces 60
	local work="$TMP/nil-match-rejection" timeout backend rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	printf 'fn main() {\n\tvalue = match true { true: nil; ?: 7 }\n}\n' > "$work/invalid.meh"
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 5 20 "$MEHC" build "$work/invalid.meh" -o "$work/$backend.o" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		[[ "$rc" == 1 && ! -e "$work/$backend.o" ]] && \
			grep -Fq 'match case results must all be nil' "$work/$backend.log" && \
			grep -Fq "$work/invalid.meh:2" "$work/$backend.log" || {
			cat "$work/$backend.log" >&2; return 1;
		}
	done
	printf 'nil match check: incompatible scalar arms retain their source-labelled diagnostic\n'
}

check_result_match_functions() {
	check_string_memory result_match_functions "$DIR/result_match_functions.meh" yes source-runtime
	check_verbose_direct "$DIR/result_match_functions.meh" 0 result-match-functions 60
	local work="$TMP/function-match-rejection" backend kind rc expected
	mkdir -p "$work"
	for kind in count type result; do
		case "$kind" in
			count) printf 'fn outcome(v:int64) int64,error { ret v,nil }\nfn main() { callback = outcome; match callback() { OK(_): nil; Err(_): nil } }\n' > "$work/$kind.meh"; expected='wrong number of arguments to function value' ;;
			type) printf 'fn outcome(v:int64) int64,error { ret v,nil }\nfn main() { callback = outcome; match (callback)("bad") { OK(_): nil; Err(_): nil } }\n' > "$work/$kind.meh"; expected='argument 1 to function value requires int64, got string' ;;
			result) printf 'fn outcome(v:int64) int64 { ret v }\nfn main() { callback = outcome; match callback(1) { OK(_): nil; Err(_): nil } }\n' > "$work/$kind.meh"; expected='result patterns require a call returning a value and an error' ;;
		esac
		for backend in darwin-arm64 llvm; do
			set +e
			MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-$kind-cache" \
				gtimeout -k 5 20 "$MEHC" build "$work/$kind.meh" -o "$work/$backend-$kind.o" --force > "$work/$backend-$kind.log" 2>&1
			rc=$?
			set -e
			[[ "$rc" == 1 && ! -e "$work/$backend-$kind.o" ]] && \
				grep -Fq "$expected" "$work/$backend-$kind.log" && \
				grep -Fq "$work/$kind.meh:2" "$work/$backend-$kind.log" || {
				cat "$work/$backend-$kind.log" >&2; return 1;
			}
		done
	done
	printf 'function result match check: invalid arguments and signatures retain source-labelled diagnostics\n'
}

check_result_match_records() {
	check_string_memory result_match_records "$DIR/result_match_records.meh" no source-runtime
	check_verbose_direct "$DIR/result_match_records.meh" 0 result-match-records 60
	check_marked_output result_match_channel_records "$DIR/result_match_channel_records.meh" no source-runtime "" "" yes
	printf 'record result-match check: channel-bearing records pass through direct and LLVM error-match returns\n'
}

check_borrowed_reference_tuples() {
	check_string_memory borrowed_reference_tuples "$DIR/borrowed_reference_tuples.meh" no source-runtime
	check_verbose_direct "$DIR/borrowed_reference_tuples.meh" 0 borrowed-reference-tuples 60
	local work="$TMP/borrowed-reference-rejection" timeout backend rc
	timeout="$(command -v timeout || command -v gtimeout || true)"
	mkdir -p "$work"
	cat > "$work/manual.meh" <<'MEH'
class ManualProbe {}
@manual
fn manualBorrow(value:borrow[ManualProbe]) borrow(value) ManualProbe, int64 { ret value, 7 }
fn main() { callback = manualBorrow }
MEH
	for backend in darwin-arm64 llvm; do
		set +e
		MEH_BACKEND="${backend#darwin-arm64}" MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 5 20 "$MEHC" build "$work/manual.meh" -o "$work/$backend.o" --force > "$work/$backend.log" 2>&1
		rc=$?
		set -e
		[[ "$rc" == 1 && ! -e "$work/$backend.o" ]] && \
			grep -Fq 'borrowed value cannot escape into an owning result' "$work/$backend.log" && \
			grep -Fq "$work/manual.meh:4" "$work/$backend.log" || {
			cat "$work/$backend.log" >&2; return 1;
		}
	done
	printf 'borrowed reference check: manual tuple adapters retain their source-labelled escape diagnostic\n'
}

check_match_expression_subjects() {
	check_string_memory match_expression_subjects "$DIR/match_expression_subjects.meh" no source-runtime
	check_verbose_direct "$DIR/match_expression_subjects.meh" 0 match-expression-subjects 60
}

check_match_expression_records() {
	check_string_memory match_expression_records "$DIR/match_expression_records.meh" no source-runtime
	check_verbose_direct "$DIR/match_expression_records.meh" 0 match-expression-records 60
}

check_match_expressions() {
	check_string_memory match_expressions "$DIR/match_expressions.meh" no source-runtime
	check_verbose_direct "$DIR/match_expressions.meh" 0 match-expressions 60
	check_marked_output match_expression_channel_records "$DIR/match_expression_channel_records.meh" no source-runtime "" "" yes
	printf 'match expression check: channel-bearing record results and nil/non-nil error branches match both backends\n'
}

check_value_match() {
	local fixture="$DIR/value_match.meh" backend executable rc work="$TMP/value_match" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: value match checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'value match ok\n' > "$work/expected.stdout"
	printf 'value match stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s value match fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s value match %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for value_match (%s)\n' "$suffix" >&2; return 1;
		}
	done
	printf 'class Unsupported {}\nfn main() int64 {\n\tvalue = new Unsupported\n\tmatch value { case nil: { ret 1 }; default: { ret 0 } }\n}\n' > "$work/unsupported.meh"
	set +e
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/unsupported-cache" \
		"$timeout" 60 "$MEHC" build "$work/unsupported.meh" -o "$work/unsupported.o" --force > "$work/unsupported.log" 2>&1
	rc=$?
	set -e
	if (( rc == 0 || rc == 124 )) || [[ -e "$work/unsupported.o" ]] ||
		! grep -Fq 'supports integer, boolean, string and floating value matches only' "$work/unsupported.log" ||
		! grep -Fq "$work/unsupported.meh:4" "$work/unsupported.log"; then
		printf 'error: unsupported value match failed without a prompt source-labelled diagnostic\n' >&2
		cat "$work/unsupported.log" >&2; return 1
	fi
	printf 'fn main() int64 {\n\tmatch "minimal" { case "minimal": { ret 0 }; default: { ret 1 } }\n}\n' > "$work/minimal.meh"
	if ! MEH_BACKEND= MEH_CACHE_DIR="$work/minimal-cache" \
		"$timeout" 60 "$MEHC" build "$work/minimal.meh" -o "$work/minimal" --force > "$work/minimal.log" 2>&1; then
		cat "$work/minimal.log" >&2; return 1
	fi
	"$timeout" 10 "$work/minimal" > "$work/minimal.stdout" 2> "$work/minimal.stderr"
	[[ ! -s "$work/minimal.stdout" && ! -s "$work/minimal.stderr" ]] || { printf 'error: minimal string match emitted unexpected output\n' >&2; return 1; }
	printf 'value match check: strings, integers, enums, booleans, floats, grouped cases, nested matches, scoped locals and loop control match both backends\n'
}

check_compact_results() {
	local fixture="$DIR/compact_results.meh" backend executable rc work="$TMP/compact_results" timeout suffix
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: compact result checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	printf 'compact results ok\n' > "$work/expected.stdout"
	printf 'compact results stderr ok\n' > "$work/expected.stderr"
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
		[[ "$rc" == 0 ]] || { printf 'error: %s compact result fixture returned %s\n' "$backend" "$rc" >&2; return 1; }
		for suffix in stdout stderr; do
			cmp -s "$work/expected.$suffix" "$work/$backend.$suffix" || {
				printf 'error: %s compact result %s differs from expected bytes\n' "$backend" "$suffix" >&2; return 1;
			}
		done
	done
	for suffix in stdout stderr status; do
		cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || {
			printf 'error: direct and LLVM differ for compact_results (%s)\n' "$suffix" >&2; return 1;
		}
	done
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$work/abi-cache" \
		"$timeout" 60 "$MEHC" build "$DIR/compact_results_abi.meh" -o "$work/abi-direct.o" --force > "$work/abi-build.log" 2>&1 || { cat "$work/abi-build.log" >&2; return 1; }
	"$timeout" 30 "$LLC" -filetype=obj -O2 -relocation-model=pic "--mtriple=arm64-apple-macosx11.0.0" "$DIR/compact_results_abi.ll" -o "$work/abi-llvm.o"
	"$timeout" 30 clang -target "$TRIPLE" "$work/abi-direct.o" "$work/abi-llvm.o" -o "$work/abi"
	"$timeout" 10 "$work/abi" > "$work/abi.stdout" 2> "$work/abi.stderr"
	[[ ! -s "$work/abi.stdout" && ! -s "$work/abi.stderr" ]] || { printf 'error: compact result ABI checker emitted unexpected output\n' >&2; return 1; }
	{
		printf 'fn packed() bool, bool, bool, bool, bool, bool, bool, bool, bool {\n'
		for (( i=0; i<520; i++ )); do printf '\tlocal%d:int64 = %d\n' "$i" "$i"; done
		printf '\tret true, false, true, false, true, false, true, false, true\n}\nfn main() int64 {\n'
		for (( i=0; i<520; i++ )); do printf '\tlocal%d:int64 = %d\n' "$i" "$i"; done
		printf '\ta, b, c, d, e, f, g, h, i = packed()\n\tif !a or b or !c or d or !e or f or !g or h or !i { ret 1 }\n\tret 0\n}\n'
	} > "$work/large_frame.meh"
	MEH_BACKEND= MEH_CACHE_DIR="$work/large-frame-cache" \
		"$timeout" 60 "$MEHC" build "$work/large_frame.meh" -o "$work/large-frame" --force > "$work/large-frame.log" 2>&1 || { cat "$work/large-frame.log" >&2; return 1; }
	"$timeout" 10 "$work/large-frame" > "$work/large-frame.stdout" 2> "$work/large-frame.stderr"
	[[ ! -s "$work/large-frame.stdout" && ! -s "$work/large-frame.stderr" ]] || { printf 'error: large-frame compact result checker emitted unexpected output\n' >&2; return 1; }
	printf 'compact result check: boolean registers, mixed results, indirect flag arrays, deferred cleanup, interface calls and boolean maps match both backends; LLVM/direct aggregate ABI agrees in both directions\n'
}
