check_local_integer_literal_calls() {
	local fixture="$DIR/local_integer_literal_calls.meh" object="$TMP/local-integer-literal-calls.o" timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: integer literal call check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output integer_literal_call_arguments "$fixture" no
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/local-integer-literal-call-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" --force \
		> "$TMP/local-integer-literal-call-object.log" 2>&1 || { cat "$TMP/local-integer-literal-call-object.log" >&2; return 1; }
	"$OBJDUMP" -d "$object" > "$TMP/local-integer-literal-call-object.disassembly"
	awk '
		/<[^>]*literalMiddle>:[[:space:]]*$/ { in_function=1; next }
		in_function && /<[^>]+>:[[:space:]]*$/ { in_function=0 }
		in_function && /str[[:space:]]+x[0-7], \[sp(,|\])/ { stores++ }
		in_function && /(movz|mov)[[:space:]]+x1, #[[:space:]]*(0x)?5([[:space:]]|$)/ { immediate=1 }
		in_function && /bl[[:space:]]/ {
			if (stores == 2 && immediate) found=1
			in_function=0
		}
		END { exit !found }
	' "$TMP/local-integer-literal-call-object.disassembly" || {
		printf 'error: direct literalMiddle did not target the middle literal to x1 without call spills\n' >&2; return 1;
	}
	printf 'integer literal call check: 64-bit literals target ABI registers; negative and narrow arguments retain fallback semantics\n'
}

check_scalar_immediate_add_sub() {
	local fixture="$DIR/local_scalar_immediate_add_sub.meh" object="$TMP/local-scalar-immediate-add-sub.o" timeout name op immediate disassembly
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar immediate check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output scalar_immediate_add_sub "$fixture" no
	check_zero_division immediate-left $'value = 4 / 0 + 1' 2
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/scalar-immediate-add-sub-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --force \
		> "$TMP/scalar-immediate-add-sub-object.log" 2>&1 || { cat "$TMP/scalar-immediate-add-sub-object.log" >&2; return 1; }
	for name in addZero add4095 sub4095 signedWrap narrowSigned narrowUnsigned sideEffectLeft nestedSideEffectLeft; do
		disassembly="$TMP/scalar-immediate-add-sub-$name.disassembly"
		"$OBJDUMP" -dr --disassemble-symbols="_$name" "$object" > "$disassembly"
		grep -Eq "<_[^>]*$name>:" "$disassembly" || { printf 'error: missing direct function symbol %s\n' "$name" >&2; return 1; }
		case "$name" in
			addZero) op=add; immediate='0(x0)?' ;;
			add4095) op=add; immediate='0xfff' ;;
			sub4095) op=sub; immediate='0xfff' ;;
			signedWrap) op=add; immediate='0x1' ;;
			narrowSigned) op=add; immediate='0x1' ;;
			narrowUnsigned) op=add; immediate='0x1' ;;
			*) op=; immediate= ;;
		esac
		if [[ -n "$op" ]] && ! grep -Eq "$op[[:space:]]+x0, x0, #$immediate([[:space:]]|$)" "$disassembly"; then
			printf 'error: direct %s did not use the expected add/sub immediate\n' "$name" >&2; return 1;
		fi
	done
	"$OBJDUMP" -dr --disassemble-symbols=_add4096 "$object" > "$TMP/scalar-immediate-add-sub-add4096.disassembly"
	grep -Eq '<_add4096>:' "$TMP/scalar-immediate-add-sub-add4096.disassembly" &&
		grep -Eq '(movz|mov)[[:space:]]+x0, #0x1000' "$TMP/scalar-immediate-add-sub-add4096.disassembly" &&
		grep -Eq 'add[[:space:]]+x0, x9, x0' "$TMP/scalar-immediate-add-sub-add4096.disassembly" || {
		printf 'error: direct add4096 did not retain register-operand fallback\n' >&2; return 1;
	}
	grep -Eq 'sxtb[[:space:]]+x0, w0' "$TMP/scalar-immediate-add-sub-narrowSigned.disassembly" || {
		printf 'error: narrow signed addition lost its result normalisation\n' >&2; return 1;
	}
	grep -Eq 'uxtb[[:space:]]+w0, w0' "$TMP/scalar-immediate-add-sub-narrowUnsigned.disassembly" || {
		printf 'error: narrow unsigned addition lost its result normalisation\n' >&2; return 1;
	}
	for name in sideEffectLeft nestedSideEffectLeft; do
		disassembly="$TMP/scalar-immediate-add-sub-$name.disassembly"
		[[ "$(grep -Ec '[[:space:]]bl[[:space:]]' "$disassembly" || true)" == 1 ]] || {
			printf 'error: direct %s did not evaluate its side-effecting left expression exactly once\n' "$name" >&2; return 1;
		}
	done
	printf 'scalar immediate add/sub check: zero through 4095 use immediates; 4096 falls back; side effects, wrapping, narrow types and zero-divisor diagnostics are preserved\n'
}

check_inline_scalar_division_zero() {
	local fixture timeout backend executable rc location line label expected
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar inline check requires timeout or gtimeout\n' >&2; return 1; }
	for label in callee caller; do
		if [[ "$label" == callee ]]; then
			fixture="$DIR/local_scalar_call_inline_zero.meh"
			line=3
		else
			fixture="$DIR/local_scalar_call_inline_caller_zero.meh"
			line=9
		fi
		for backend in darwin-arm64 llvm; do
			executable="$TMP/scalar-inline-zero-$label-$backend"
			MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$TMP/scalar-inline-zero-$label-$backend-cache" \
				"$timeout" -k 10 60 "$MEHC" build "$fixture" -o "$executable" --force \
				> "$TMP/scalar-inline-zero-$label-$backend-build.log" 2>&1 || {
				cat "$TMP/scalar-inline-zero-$label-$backend-build.log" >&2; return 1;
			}
			set +e
			"$timeout" -k 10 10 "$executable" > "$TMP/scalar-inline-zero-$label-$backend.stdout" 2> "$TMP/scalar-inline-zero-$label-$backend.stderr"
			rc=$?
			set -e
			location="$fixture"
			if [[ "$backend" == llvm ]]; then location=source; fi
			expected="runtime: integer division by zero at $location:$line"
			printf '%s\n' "$expected" > "$TMP/scalar-inline-zero-$label-$backend.expected-stderr-prefix"
			: > "$TMP/scalar-inline-zero-$label-$backend.expected-stdout"
			printf '%s\n' 134 > "$TMP/scalar-inline-zero-$label-$backend.expected-status"
			printf '%s\n' "$rc" > "$TMP/scalar-inline-zero-$label-$backend.actual-status"
			if (( rc != 134 )) || [[ -s "$TMP/scalar-inline-zero-$label-$backend.stdout" ]] ||
				[[ "$(head -n 1 "$TMP/scalar-inline-zero-$label-$backend.stderr")" != "$expected" ]] ||
				[[ ! -s "$TMP/scalar-inline-zero-$label-$backend.stderr" ]]; then
				printf 'error: %s %s zero divisor did not retain the source-labelled trap\n' "$backend" "$label" >&2
				cat "$TMP/scalar-inline-zero-$label-$backend.stdout" "$TMP/scalar-inline-zero-$label-$backend.stderr" >&2
				return 1
			fi
			cmp -s "$TMP/scalar-inline-zero-$label-$backend.expected-stdout" "$TMP/scalar-inline-zero-$label-$backend.stdout" || return 1
			cmp -s "$TMP/scalar-inline-zero-$label-$backend.expected-status" "$TMP/scalar-inline-zero-$label-$backend.actual-status" || return 1
		done
	done
	printf 'scalar inline check: callee and caller zero divisors retain source locations in both backends\n'
}

check_scalar_call_inlining() {
	local fixture="$DIR/local_scalar_call_inline.meh" object="$TMP/local-scalar-call-inline.o" timeout name expected
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar inline check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output scalar_inline_calls "$fixture" no
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/local-scalar-call-inline-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" --force \
		> "$TMP/local-scalar-call-inline-object.log" 2>&1 || { cat "$TMP/local-scalar-call-inline-object.log" >&2; return 1; }
	for name in fastPath dynamicPath fallbackPath unsignedPath narrowPath assignmentPath conditionalPath ninePath negatePath complementPath repeatedPath shiftPath wrappingPath; do
		case "$name" in
			fastPath|negatePath|complementPath|repeatedPath|shiftPath|wrappingPath|unsignedPath|assignmentPath|conditionalPath) expected=0 ;;
			dynamicPath) expected=1 ;;
			fallbackPath) expected=2 ;;
			*) expected=1 ;;
		esac
		"$OBJDUMP" -dr --disassemble-symbols="_$name" "$object" > "$TMP/local-scalar-call-inline-object-$name.disassembly"
		awk -v target="$name" -v expected="$expected" '
			$0 ~ "<_[^>]*" target ">:" { found=1 }
			/\tbl[[:space:]]/ { calls++ }
			END { exit !(found && calls == expected) }
		' "$TMP/local-scalar-call-inline-object-$name.disassembly" || {
			printf 'error: direct %s has an unexpected number of calls (expected %s)\n' "$name" "$expected" >&2; return 1;
		}
	done
	grep -Eq 'ARM64_RELOC_BRANCH26[[:space:]]+_mehfn\.divZero' "$TMP/local-scalar-call-inline-object-dynamicPath.disassembly" || {
		printf 'error: direct dynamicPath lost the checked zero-divisor trap relocation\n' >&2; return 1;
	}
	if grep -Eq 'ARM64_RELOC_BRANCH26[[:space:]]+_step([[:space:]]|$)' "$TMP/local-scalar-call-inline-object-dynamicPath.disassembly"; then
		printf 'error: direct dynamicPath retained an out-of-line step call\n' >&2; return 1;
	fi
	awk '
		/<[^>]*fastPath>:/ { in_function=1; next }
		in_function && /^[[:space:]]*[[:xdigit:]]+ <[^.][^>]*>:/ { in_function=0 }
		in_function && /(65521|0xfff1)/ { constant=1 }
		END { exit !constant }
	' "$TMP/local-scalar-call-inline-object-fastPath.disassembly" || {
		printf 'error: direct fastPath did not propagate its nonzero divisor literal\n' >&2; return 1;
	}
	check_inline_scalar_division_zero
	bash "$DIR/../../tests/toolchain/darwin_arm64_coroutine_scalar_inline_test.sh" "$MEHC" "$DIR/../../stdlib"
	bash "$DIR/../../tests/toolchain/darwin_arm64_scalar_helper_inline_test.sh" "$MEHC" "$DIR/../../stdlib"
	printf 'scalar inline check: constant and dynamic divisors inline; side-effecting arguments retain calls\n'
}

check_scalar_parameter_cache() {
	local fixture="$DIR/local_scalar_parameter_cache.meh" object="$TMP/local-scalar-parameter-cache.o" timeout name disassembly reg abi i
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar parameter cache check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output scalar_parameter_cache "$fixture" no
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/local-scalar-parameter-cache-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --force \
		> "$TMP/local-scalar-parameter-cache-object.log" 2>&1 || { cat "$TMP/local-scalar-parameter-cache-object.log" >&2; return 1; }
	for name in roll fiveCache localNameCompound; do
		disassembly="$TMP/local-scalar-parameter-cache-$name.disassembly"
		"$OBJDUMP" -dr --disassemble-symbols="_$name" "$object" > "$disassembly"
		grep -Eq "<_[^>]*$name>:" "$disassembly" || { printf 'error: missing direct function symbol %s\n' "$name" >&2; return 1; }
		if [[ "$name" == roll || "$name" == fiveCache ]]; then
			home_offsets='0|8'
			if [[ "$name" == fiveCache ]]; then home_offsets='0|8|10|18|20'; fi
			if grep -Eq "str[[:space:]]+x0, \\[sp(, #0x($home_offsets))?\\]" "$disassembly" ||
				grep -Eq "ldr[[:space:]]+x[0-9]+, \\[sp(, #0x($home_offsets))?\\]" "$disassembly"; then
				printf 'error: direct %s still homes or reloads a cached parameter\n' "$name" >&2; return 1;
			fi
			grep -Eq 'mov[[:space:]]+x11, x0' "$disassembly" || { printf 'error: direct %s did not cache parameter 1 in x11\n' "$name" >&2; return 1; }
			if [[ "$name" == roll ]]; then
				grep -Eq 'mov[[:space:]]+x12, x1' "$disassembly" || { printf 'error: direct roll did not cache parameter 2 in x12\n' >&2; return 1; }
				grep -Eq 'mov[[:space:]]+x9, x11' "$disassembly" || { printf 'error: direct roll multiply-add did not read cached state\n' >&2; return 1; }
				grep -Eq 'mov[[:space:]]+x0, x12' "$disassembly" || { printf 'error: direct roll did not read cached value\n' >&2; return 1; }
				grep -Eq 'madd[[:space:]]+x0, x9, x10, x0' "$disassembly" || { printf 'error: direct roll lost its multiply-add fast path\n' >&2; return 1; }
			elif [[ "$name" == fiveCache ]]; then
				for i in 2 3 4 5; do
					reg=$((10 + i))
					abi=$((i - 1))
					grep -Eq "mov[[:space:]]+x$reg, x$abi" "$disassembly" || { printf 'error: direct fiveCache did not cache parameter %d in x%d\n' "$i" "$reg" >&2; return 1; }
				done
			fi
			if grep -Eq '[[:space:]]bl(r)?[[:space:]]' "$disassembly"; then
				printf 'error: direct cached scalar leaf %s unexpectedly contains a call\n' "$name" >&2; return 1;
			fi
		fi
	done
	grep -Eq 'mov[[:space:]]+x0, x12' "$TMP/local-scalar-parameter-cache-localNameCompound.disassembly" || {
		printf 'error: direct compound RHS did not read its cached parameter register\n' >&2; return 1;
	}
	for name in mutationFallback dynamicFallback callFallback narrowFallback sixFallback; do
		disassembly="$TMP/local-scalar-parameter-cache-$name.disassembly"
		"$OBJDUMP" -dr --disassemble-symbols="_$name" "$object" > "$disassembly"
		grep -Eq 'str[[:space:]]+x0, \[sp' "$disassembly" || { printf 'error: direct %s did not retain its ordinary parameter home\n' "$name" >&2; return 1; }
		if grep -Eq 'mov[[:space:]]+x11, x0' "$disassembly"; then
			printf 'error: direct ineligible function %s used the parameter cache\n' "$name" >&2; return 1;
		fi
	done
	printf 'scalar parameter cache check: eligible leaves cache x11-x15; mutation, dynamic division, calls, narrow types and six parameters fall back\n'
}

scalar_local_cache_has_stack_access() {
	local disassembly="$1" hex_offset="$2" decimal_offset="$3"
	if [[ "$decimal_offset" == 0 ]]; then
		grep -Eiq "(ldr|str)[[:space:]]+[^,]+, \\[sp\\]([[:space:]]|$)" "$disassembly" ||
			grep -Eiq "(ldr|str)[[:space:]]+[^,]+, \\[sp, #(0x$hex_offset|$decimal_offset)\\]" "$disassembly"
		return $?
	fi
	grep -Eiq "(ldr|str)[[:space:]]+[^,]+, \\[sp, #(0x$hex_offset|$decimal_offset)\\]" "$disassembly"
}

slice_object_symbol() {
	local nm_symbols="$1" name="$2" whole_object="$3" disassembly="$4" start end
	start="$(awk -v target="_$name" '$2 == "T" && $3 == target { print $1; exit }' "$nm_symbols")"
	[[ -n "$start" ]] || { printf 'error: llvm-nm has no global text symbol _%s\n' "$name" >&2; return 1; }
	end="$(awk -v target="_$name" 'BEGIN { seen=0 } $2 == "T" { if (seen) { print $1; exit } if ($3 == target) seen=1 } END { if (!seen) exit 1 }' "$nm_symbols")"
	[[ -n "$end" ]] || end=7fffffffffffffff
	SCALAR_START="$start" SCALAR_END="$end" perl -ne 'if (/^\s*([[:xdigit:]]+)(?::|\s+<[^>]+>:)/) { $address=hex($1); print if $address >= hex($ENV{SCALAR_START}) && $address < hex($ENV{SCALAR_END}); }' "$whole_object" > "$disassembly"
	[[ -s "$disassembly" ]] || { printf 'error: empty whole-object disassembly slice for _%s\n' "$name" >&2; return 1; }
}

check_scalar_local_cache() {
	local fixture="$DIR/local_scalar_local_cache.meh" object="$TMP/local-scalar-local-cache.o" timeout name disassembly nm symbols spec offset decimal reg
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: scalar local cache check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output scalar_local_cache "$fixture" no
	MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/local-scalar-local-cache-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --force \
		> "$TMP/local-scalar-local-cache-object.log" 2>&1 || { cat "$TMP/local-scalar-local-cache-object.log" >&2; return 1; }
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/local-scalar-local-cache-object.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/local-scalar-local-cache-object.disassembly-all"
	symbols="$TMP/local-scalar-local-cache-object.symbols"
	for name in defaultZero localInit localReassign branchAssign branchDeclarationFallback capacity compoundCachedRHS nestedCompoundTarget callFallback narrowFallback loopFallback; do
		disassembly="$TMP/local-scalar-local-cache-$name.disassembly"
		slice_object_symbol "$symbols" "$name" "$TMP/local-scalar-local-cache-object.disassembly-all" "$disassembly" || return 1
	done
	for spec in defaultZero:8:8 localInit:8:8 localReassign:8:8 branchAssign:10:16; do
		name="${spec%%:*}"; spec="${spec#*:}"; offset="${spec%%:*}"; decimal="${spec#*:}"
		disassembly="$TMP/local-scalar-local-cache-$name.disassembly"
		if scalar_local_cache_has_stack_access "$disassembly" "$offset" "$decimal"; then
			printf 'error: direct %s still accesses cached local stack slot 0x%s\n' "$name" "$offset" >&2; return 1;
		fi
	done
	grep -Eq 'mov[[:space:]]+x12, (xzr|#0x?0)' "$TMP/local-scalar-local-cache-defaultZero.disassembly" || {
		printf 'error: defaultZero did not initialise its cached local register\n' >&2; return 1;
	}
	grep -Eq 'mov[[:space:]]+x12, x0' "$TMP/local-scalar-local-cache-localInit.disassembly" || {
		printf 'error: localInit did not store its assigned local in x12\n' >&2; return 1;
	}
	grep -Eq 'mov[[:space:]]+x12, x0' "$TMP/local-scalar-local-cache-localReassign.disassembly" || {
		printf 'error: localReassign did not preserve repeated assignments in x12\n' >&2; return 1;
	}
	grep -Eq 'mov[[:space:]]+x13, x0' "$TMP/local-scalar-local-cache-branchAssign.disassembly" || {
		printf 'error: branchAssign did not assign its cached local in x13\n' >&2; return 1;
	}
	disassembly="$TMP/local-scalar-local-cache-capacity.disassembly"
	for spec in 10:16 18:24 20:32; do
		offset="${spec%%:*}"; decimal="${spec#*:}"
		if scalar_local_cache_has_stack_access "$disassembly" "$offset" "$decimal"; then
			printf 'error: direct capacity still accesses cached local stack slot 0x%s\n' "$offset" >&2; return 1;
		fi
	done
	for reg in x13 x14 x15; do
		grep -Eq "mov[[:space:]]+$reg," "$disassembly" || { printf 'error: capacity did not assign a cached local through %s\n' "$reg" >&2; return 1; }
	done
	scalar_local_cache_has_stack_access "$disassembly" 28 40 || {
		printf 'error: direct capacity did not keep the fourth local on stack slot 0x28\n' >&2; return 1;
	}
	disassembly="$TMP/local-scalar-local-cache-compoundCachedRHS.disassembly"
	if scalar_local_cache_has_stack_access "$disassembly" 18 24; then
		printf 'error: direct compoundCachedRHS spilled its cached RHS local\n' >&2; return 1;
	fi
	grep -Eq 'mov[[:space:]]+x0, x13' "$disassembly" || {
		printf 'error: compound RHS did not read its cached local register\n' >&2; return 1;
	}
	scalar_local_cache_has_stack_access "$disassembly" 10 16 || {
		printf 'error: direct compoundCachedRHS did not retain its compound target stack slot\n' >&2; return 1;
	}
	disassembly="$TMP/local-scalar-local-cache-nestedCompoundTarget.disassembly"
	scalar_local_cache_has_stack_access "$disassembly" 10 16 || {
		printf 'error: nested compound target did not remain stack-backed\n' >&2; return 1;
	}
	grep -Eq "<\\.L[^>]*>:" "$TMP/local-scalar-local-cache-branchAssign.disassembly" || { printf 'error: branchAssign slice omitted local labels\n' >&2; return 1; }
	disassembly="$TMP/local-scalar-local-cache-branchDeclarationFallback.disassembly"
	for spec in 0:0 10:16; do
		offset="${spec%%:*}"; decimal="${spec#*:}"
		scalar_local_cache_has_stack_access "$disassembly" "$offset" "$decimal" || {
			printf 'error: branchDeclarationFallback did not retain its stack-backed parameter/branch local at 0x%s\n' "$offset" >&2; return 1;
		}
	done
	if grep -Eq 'mov[[:space:]]+x1[1-5], x0' "$disassembly"; then
		printf 'error: branchDeclarationFallback cached registers despite a branch-local declaration\n' >&2; return 1;
	fi
	for name in callFallback narrowFallback loopFallback; do
		disassembly="$TMP/local-scalar-local-cache-$name.disassembly"
		grep -Eiq 'str[[:space:]]+x0, .sp(, #0x?0)?.' "$disassembly" || {
			printf 'error: direct %s did not retain its ordinary parameter home\n' "$name" >&2; return 1;
		}
	done
	for name in defaultZero localInit localReassign branchAssign capacity compoundCachedRHS nestedCompoundTarget; do
		disassembly="$TMP/local-scalar-local-cache-$name.disassembly"
		if grep -Eq '[[:space:]]bl(r)?[[:space:]]' "$disassembly"; then
			printf 'error: direct cached scalar local leaf %s unexpectedly contains a call\n' "$name" >&2; return 1;
		fi
	done
	printf 'scalar local cache check: assigned locals use remaining registers; compound targets and excess locals stay stack-backed\n'
}

loop_induction_cache_has_order() {
	awk '
	function stackhome() {
		if (match($0, /\[sp[^]]*\]/)) return substr($0, RSTART, RLENGTH)
		return ""
	}
	/ldr[[:space:]]+x11, \[sp/ {
		home = stackhome()
		if (home != "") { loaded[home] = NR; start[home] = 0; updated[home] = 0; end[home] = 0 }
	}
	/<\.Lmeh[[:digit:]]+>:/ {
		for (home in loaded) {
			if (loaded[home] < NR && !start[home] && !updated[home]) start[home] = NR
			else if (updated[home] && updated[home] < NR) end[home] = NR
		}
	}
	/add[[:space:]]+x11, x11, #(0x)?1([[:space:]]|$)/ {
		for (home in loaded) if (loaded[home] < NR && start[home] && !updated[home]) updated[home] = NR
	}
	/str[[:space:]]+x11, \[sp/ {
		home = stackhome()
		if (loaded[home] && loaded[home] < start[home] && start[home] < updated[home] && updated[home] < end[home] && end[home] < NR) ok = 1
	}
	END { exit !ok }
	' "$1"
}

loop_state_cache_has_clean_homes() {
	awk '
	function home(line) {
		if (match(line, /\[sp(, #[^]]+)?\]/)) return substr(line, RSTART, RLENGTH)
		return ""
	}
	/ldr[[:space:]]+x(11|12|13), \[sp/ {
		line = $0
		sub(/^.*ldr[[:space:]]+/, "", line)
		reg = substr(line, 1, 3)
		homes[reg] = home($0)
		loaded[reg] = 1
	}
	loaded["x11"] && loaded["x12"] && loaded["x13"] { armed = 1 }
	armed && !active && !done && /<\.Lmeh[[:digit:]]+>:/ { active = 1 }
	active && !end && /b\.(eq|ne|lt|le|gt|ge|hi|ls|lo|hs)/ {
		line = $0
		if (match(line, /<\.Lmeh[[:digit:]]+>/)) end = substr(line, RSTART + 1, RLENGTH - 2)
	}
	active && end != "" && index($0, "<" end ">:") { active = 0; done = 1 }
	active && /\[(sp)(, #[^]]+)?\]/ {
		access = home($0)
		for (reg in homes) if (access == homes[reg]) dirty[reg] = 1
	}
	END {
		if (!done || !loaded["x11"] || !loaded["x12"] || !loaded["x13"]) exit 1
		for (reg in homes) if (dirty[reg]) exit 1
	}
	' "$1"
}

check_loop_counter_after() {
	check_marked_output loop_counter_after "$DIR/loop_counter_after.meh" no source-runtime "" "" yes
}

check_loop_induction_cache() {
	local fixture="$DIR/loop_induction_cache.meh" object="$TMP/loop-induction-cache.o" timeout nm symbols all disassembly name load_line label_line update_line spill_line end_label_line load_home spill_home
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: loop induction cache check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output loop_induction_cache "$fixture" no source-runtime
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/loop-induction-cache-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/loop-induction-cache-object.build.log" 2>&1; then
		cat "$TMP/loop-induction-cache-object.build.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/loop-induction-cache-object.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/loop-induction-cache-object.disassembly-all"
	symbols="$TMP/loop-induction-cache-object.symbols"
	all="$TMP/loop-induction-cache-object.disassembly-all"
	for name in cachedLoop cachedZeroLoop cachedSequential fallbackBodyCall fallbackIndexWrite fallbackStride fallbackNested fallbackReturn fallbackDefer; do
		disassembly="$TMP/loop-induction-cache-$name.disassembly"
		slice_object_symbol "$symbols" "$name" "$all" "$disassembly" || return 1
	done
	for name in cachedLoop cachedZeroLoop cachedSequential; do
		disassembly="$TMP/loop-induction-cache-$name.disassembly"
		grep -Eq 'ldr[[:space:]]+x11, \[sp' "$disassembly" || {
			printf 'error: direct %s did not load the cached induction value into x11\n' "$name" >&2; return 1;
		}
		grep -Eq 'add[[:space:]]+x11, x11, #(0x)?1([[:space:]]|$)' "$disassembly" || {
			printf 'error: direct %s did not update the induction value in x11\n' "$name" >&2; return 1;
		}
		grep -Eq 'mov[[:space:]]+x(0|9), x11' "$disassembly" || {
			printf 'error: direct %s does not consume the cached induction register in loop control/body code\n' "$name" >&2; return 1;
		}
		grep -Eq 'str[[:space:]]+x11, \[sp' "$disassembly" || {
			printf 'error: direct %s did not write the final induction value back to its stack home\n' "$name" >&2; return 1;
		}
		if ! loop_induction_cache_has_order "$disassembly"; then
			printf 'error: direct %s does not load x11, update within the loop and spill to the same stack home after the shared exit\n' "$name" >&2; return 1
		fi
	done
	for name in fallbackBodyCall fallbackIndexWrite fallbackStride fallbackNested fallbackReturn fallbackDefer; do
		if grep -Eq 'add[[:space:]]+x11, x11, #' "$TMP/loop-induction-cache-$name.disassembly"; then
			printf 'error: ineligible direct %s unexpectedly used the x11 induction update\n' "$name" >&2; return 1;
		fi
	done
	printf 'loop induction cache check: eligible unit-stride scalar loops use x11; calls, indexed writes, stride changes, nested loops, body returns and defer fall back\n'
}

check_loop_state_cache() {
	local fixture="$DIR/loop_induction_cache.meh" object="$TMP/loop-state-cache.o" timeout nm symbols all disassembly name local_loads local_spills
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: loop state cache check requires timeout or gtimeout\n' >&2; return 1; }
	printf 'loop induction cache ok\n' > "$TMP/loop-state-cache.expected"
	: > "$TMP/loop-state-cache.empty.stderr"
	check_marked_output loop_state_cache "$fixture" no source-runtime "$TMP/loop-state-cache.expected" "$TMP/loop-state-cache.empty.stderr"
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/loop-state-cache-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/loop-state-cache-object.build.log" 2>&1; then
		cat "$TMP/loop-state-cache-object.build.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/loop-state-cache-object.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/loop-state-cache-object.disassembly-all"
	symbols="$TMP/loop-state-cache-object.symbols"
	all="$TMP/loop-state-cache-object.disassembly-all"
	for name in cachedLoopState cachedSequentialState fallbackFiveStateTargets fallbackShadowedState; do
		disassembly="$TMP/loop-state-cache-$name.disassembly"
		slice_object_symbol "$symbols" "$name" "$all" "$disassembly" || return 1
	done
	disassembly="$TMP/loop-state-cache-cachedLoopState.disassembly"
	if ! loop_state_cache_has_clean_homes "$disassembly"; then
		printf 'error: direct cachedLoopState has recurrent loop-body accesses to an induction/state home\n' >&2; return 1
	fi
	for reg in x11 x12 x13; do
		local_loads="$(grep -Ec "ldr[[:space:]]+$reg, \\[sp" "$disassembly" || true)"
		local_spills="$(grep -Ec "str[[:space:]]+$reg, \\[sp" "$disassembly" || true)"
		[[ "$local_loads" == 1 && "$local_spills" == 1 ]] || {
			printf 'error: direct cachedLoopState has %s home loads and %s home spills for cached register %s, expected one shared-exit load/store\n' "$local_loads" "$local_spills" "$reg" >&2; return 1;
		}
	done
	grep -Eq 'mov[[:space:]]+x12, x0' "$disassembly" || {
		printf 'error: direct cachedLoopState did not mutate its first cached state in x12\n' >&2; return 1;
	}
	grep -Eq 'mov[[:space:]]+x13, x0' "$disassembly" || {
		printf 'error: direct cachedLoopState did not mutate its accumulator in x13\n' >&2; return 1;
	}
	disassembly="$TMP/loop-state-cache-cachedSequentialState.disassembly"
	for reg in x11 x12 x13; do
		grep -Eq "ldr[[:space:]]+$reg, \\[sp" "$disassembly" && grep -Eq "str[[:space:]]+$reg, \\[sp" "$disassembly" || {
			printf 'error: direct cachedSequentialState did not cache and spill sequential loop state in %s\n' "$reg" >&2; return 1;
		}
	done
	disassembly="$TMP/loop-state-cache-fallbackFiveStateTargets.disassembly"
	for reg in x12 x13 x14 x15; do
		grep -Eq "ldr[[:space:]]+$reg, \\[sp" "$disassembly" && grep -Eq "str[[:space:]]+$reg, \\[sp" "$disassembly" || {
			printf 'error: direct fallbackFiveStateTargets did not fill and spill available target register %s\n' "$reg" >&2; return 1;
		}
	done
	if grep -Eq 'ldr[[:space:]]+x16, \[sp|str[[:space:]]+x16, \[sp' "$disassembly"; then
		printf 'error: direct fallbackFiveStateTargets allocated a register beyond the four additional state targets\n' >&2; return 1
	fi
	grep -Eq 'str[[:space:]]+x[0-9]+, \[sp' "$disassembly" || {
		printf 'error: direct fallbackFiveStateTargets did not retain a stack-backed fifth target\n' >&2; return 1;
	}
	disassembly="$TMP/loop-state-cache-fallbackShadowedState.disassembly"
	if grep -Eq 'mov[[:space:]]+x12, x0' "$disassembly"; then
		printf 'error: direct fallbackShadowedState cached the branch-local name against the later parent home\n' >&2; return 1;
	fi
	printf 'loop state cache check: eligible loop-carried state and accumulator use x12/x13; excess and shadowed targets fall back\n'
}

check_typed_local_shadowing() {
	check_marked_output typed_local_shadowing
	check_marked_output typed_local_shadowing_memory "$DIR/typed_local_shadowing_memory.meh" yes "" "" "" yes
}

check_float_loop_cache() {
	check_marked_output float_loop_cache
	local fixture="$DIR/float_loop_cache.meh" object="$TMP/float-loop-cache.o" timeout nm symbols all name slice register home count
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: float loop cache requires timeout or gtimeout\n' >&2; return 1; }
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/float-loop-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/float-loop-object.log" 2>&1; then
		cat "$TMP/float-loop-object.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"; symbols="$TMP/float-loop.symbols"; all="$TMP/float-loop.disassembly-all"
	"$nm" -n -g --defined-only "$object" > "$symbols"
	"$OBJDUMP" -dr "$object" > "$all"
	for name in cachedFloatRecurrence cachedFloatOverflow fallbackFloat32Target fallbackFloatCall fallbackFloatParameter; do
		slice_object_symbol "$symbols" "$name" "$all" "$TMP/float-loop-$name.disassembly" || return 1
	done
	slice="$TMP/float-loop-cachedFloatRecurrence.disassembly"
	for register in x11 d16 d17; do
		for name in ldr str; do
			count="$(grep -Ec "$name[[:space:]]+$register, \\[sp" "$slice" || true)"
			[[ "$count" == 1 ]] || { printf 'error: recurrence %s has %s %s home accesses\n' "$register" "$count" "$name" >&2; return 1; }
		done
		home="$(sed -nE "s/.*ldr[[:space:]]+$register, (\\[sp[^]]*\\]).*/\\1/p" "$slice")"
		[[ -n "$home" ]] || { printf 'error: missing recurrence %s home\n' "$register" >&2; return 1; }
		count="$(grep -Fc "$home" "$slice" || true)"
		name=4; if [[ "$register" == x11 ]]; then name=3; fi
		[[ "$count" == "$name" ]] || { printf 'error: recurrence %s home has repeated loop accesses (%s)\n' "$register" "$count" >&2; return 1; }
	done
	for register in d16 d17; do
		grep -Eq "fmov[[:space:]]+$register, d0" "$slice" || { printf 'error: recurrence does not update %s\n' "$register" >&2; return 1; }
	done
	for register in d16 d17 d18 d19; do
		grep -Eq "fmov[[:space:]]+$register, d0" "$TMP/float-loop-cachedFloatOverflow.disassembly" || { printf 'error: overflow loop does not use %s\n' "$register" >&2; return 1; }
	done
	if grep -Eq '\b(d|s|v|q|h|b)20\b' "$TMP/float-loop-cachedFloatOverflow.disassembly"; then
		printf 'error: overflow loop uses a fifth floating cache register\n' >&2; return 1
	fi
	for name in fallbackFloat32Target fallbackFloatCall fallbackFloatParameter; do
		if grep -Eq '\b(d|s|v|q|h|b)(16|17|18|19)\b' "$TMP/float-loop-$name.disassembly"; then
			printf 'error: %s unexpectedly uses floating cache registers\n' "$name" >&2; return 1
		fi
	done
	printf 'float loop cache check: outer float64 homes preload and flush once; float32, calls and parameters stay stack-backed\n'
}

check_float_literal_rhs() {
	local fixture="$DIR/float_literal_rhs.meh" object="$TMP/float-literal-rhs.o" timeout nm symbols all name disassembly count spec op immediate expected
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: float literal RHS check requires timeout or gtimeout\n' >&2; return 1; }
	printf 'float literal RHS ok\n' > "$TMP/float-literal-rhs.expected"
	: > "$TMP/float-literal-rhs.empty.stderr"
	check_marked_output float_literal_rhs "$fixture" no source-runtime "$TMP/float-literal-rhs.expected" "$TMP/float-literal-rhs.empty.stderr"
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/float-literal-rhs-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/float-literal-rhs-object.build.log" 2>&1; then
		cat "$TMP/float-literal-rhs-object.build.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/float-literal-rhs-object.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/float-literal-rhs-object.disassembly-all"
	symbols="$TMP/float-literal-rhs-object.symbols"
	all="$TMP/float-literal-rhs-object.disassembly-all"
	for name in addZero addHalf subtractHalf multiplyTwo divideTwo compareEqualThree compareNotEqualThree compareLess compareLessEqual compareGreater compareGreaterEqual comparePool integerLeft float32Left nestedLeft effectfulLeft dynamicRight poolRight poolDecimalRight effectfulRight positiveZero negativeZero halfConstant oneConstant twoConstant; do
		disassembly="$TMP/float-literal-rhs-$name.disassembly"
		slice_object_symbol "$symbols" "$name" "$all" "$disassembly" || return 1
	done
	for spec in addZero:fadd addHalf:fadd subtractHalf:fsub multiplyTwo:fmul divideTwo:fmul; do
		name="${spec%%:*}"; op="${spec#*:}"
		grep -Eq "$op[[:space:]]+d0, d0, d1" "$TMP/float-literal-rhs-$name.disassembly" || {
			printf 'error: direct %s did not use the preserved d0 left operand and d1 RHS\n' "$name" >&2; return 1;
		}
		count="$(grep -Ec 'str[[:space:]]+d0,' "$TMP/float-literal-rhs-$name.disassembly" || true)"
		[[ "$count" == 1 ]] || { printf 'error: direct %s has %s d0 stack stores, expected only its parameter home\n' "$name" "$count" >&2; return 1; }
		count="$(grep -Ec 'ldr[[:space:]]+d0, \[sp\]' "$TMP/float-literal-rhs-$name.disassembly" || true)"
		[[ "$count" == 1 ]] || { printf 'error: direct %s did not load its float parameter home exactly once\n' "$name" >&2; return 1; }
	done
	for name in compareEqualThree compareNotEqualThree compareLess compareLessEqual compareGreater compareGreaterEqual comparePool; do
		grep -Eq 'fcmp[[:space:]]+d0, d1' "$TMP/float-literal-rhs-$name.disassembly" || {
			printf 'error: direct %s did not compare its preserved left operand with RHS in d1\n' "$name" >&2; return 1;
		}
		count="$(grep -Ec 'str[[:space:]]+d0,' "$TMP/float-literal-rhs-$name.disassembly" || true)"
		[[ "$count" == 1 ]] || { printf 'error: direct %s spilled beyond its float parameter home\n' "$name" >&2; return 1; }
		count="$(grep -Ec 'ldr[[:space:]]+d0, \[sp\]' "$TMP/float-literal-rhs-$name.disassembly" || true)"
		[[ "$count" == 1 ]] || { printf 'error: direct %s did not load its float parameter home exactly once\n' "$name" >&2; return 1; }
	done
	for spec in addZero:xzr addHalf:0.5 subtractHalf:0.5 multiplyTwo:2.0 divideTwo:0.5; do
		name="${spec%%:*}"; immediate="${spec#*:}"
		if [[ "$immediate" == xzr ]]; then
			grep -Eq 'fmov[[:space:]]+d1, xzr' "$TMP/float-literal-rhs-$name.disassembly" || {
				printf 'error: direct %s did not materialise positive zero in d1\n' "$name" >&2; return 1;
			}
		else
			pattern="${immediate/./\\.}"
			grep -Eq "fmov[[:space:]]+d1, #[[:space:]]*${pattern}0*([[:space:]]|$)" "$TMP/float-literal-rhs-$name.disassembly" || {
				printf 'error: direct %s did not materialise RHS %s in d1\n' "$name" "$immediate" >&2; return 1;
			}
		fi
	done
	for spec in halfConstant:0.5 oneConstant:1.0 twoConstant:2.0; do
		name="${spec%%:*}"; immediate="${spec#*:}"
		pattern="${immediate/./\\.}"
		grep -Eq "fmov[[:space:]]+d0, #[[:space:]]*${pattern}0*([[:space:]]|$)" "$TMP/float-literal-rhs-$name.disassembly" || {
			printf 'error: direct %s did not use an encodable fmov immediate\n' "$name" >&2; return 1;
		}
	done
	grep -Eq 'fmov[[:space:]]+d0, xzr' "$TMP/float-literal-rhs-positiveZero.disassembly" || {
		printf 'error: positive zero was not materialised from xzr\n' >&2; return 1;
	}
	if grep -Eq 'fmov[[:space:]]+d0, xzr' "$TMP/float-literal-rhs-negativeZero.disassembly" &&
		! grep -Eq 'fneg[[:space:]]+d0, d0' "$TMP/float-literal-rhs-negativeZero.disassembly"; then
		printf 'error: negative zero lost its sign after positive-zero materialisation\n' >&2; return 1;
	fi
	for name in integerLeft float32Left nestedLeft; do
		count="$(grep -Ec 'str[[:space:]]+d0,' "$TMP/float-literal-rhs-$name.disassembly" || true)"
		expected=1
		[[ "$name" == integerLeft ]] && expected=0
		[[ "$count" == "$expected" ]] || { printf 'error: direct %s has %s d0 stores, expected %s parameter-home stores\n' "$name" "$count" "$expected" >&2; return 1; }
		if [[ "$name" == nestedLeft ]]; then
			grep -Eq 'fadd[[:space:]]+d0, d0, d1' "$TMP/float-literal-rhs-$name.disassembly" && grep -Eq 'fmul[[:space:]]+d0, d0, d1' "$TMP/float-literal-rhs-$name.disassembly" || return 1
		fi
	done
	grep -Eq 'scvtf[[:space:]]+d0, x0' "$TMP/float-literal-rhs-integerLeft.disassembly" || {
		printf 'error: integer left operand was not converted before literal RHS setup\n' >&2; return 1;
	}
	grep -Eq 'fadd[[:space:]]+d0, d0, d1' "$TMP/float-literal-rhs-float32Left.disassembly" || {
		printf 'error: float32 left operand did not widen into the scalar float operation\n' >&2; return 1;
	}
	count="$(grep -Ec 'bl[[:space:]].*floatLiteralLeft' "$TMP/float-literal-rhs-effectfulLeft.disassembly" || true)"
	[[ "$count" == 1 ]] || { printf 'error: effectful left expression was emitted %s times\n' "$count" >&2; return 1; }
	count="$(grep -Ec 'str[[:space:]]+d0,' "$TMP/float-literal-rhs-effectfulLeft.disassembly" || true)"
	[[ "$count" == 0 ]] || { printf 'error: effectful left literal operation has a float scratch spill\n' >&2; return 1; }
	for name in poolRight poolDecimalRight; do
		count="$(grep -Ec 'str[[:space:]]+d0,' "$TMP/float-literal-rhs-$name.disassembly" || true)"
		[[ "$count" == 1 ]] || { printf 'error: pool literal RHS %s spilled d0 instead of targeting d1\n' "$name" >&2; return 1; }
		grep -Eq 'ldr[[:space:]]+d1, \[x[0-9]+(,|\])' "$TMP/float-literal-rhs-$name.disassembly" || {
			printf 'error: pool literal RHS %s did not load directly into d1\n' "$name" >&2; return 1;
		}
		if grep -Eq 'fmov[[:space:]]+d1, d0' "$TMP/float-literal-rhs-$name.disassembly"; then
			printf 'error: pool literal RHS %s routed through d0 instead of loading into d1\n' "$name" >&2; return 1;
		fi
	done
	for name in effectfulRight; do
		count="$(grep -Ec 'str[[:space:]]+d0,' "$TMP/float-literal-rhs-$name.disassembly" || true)"
		[[ "$count" -ge 2 ]] || { printf 'error: direct %s did not retain its stack-backed float fallback\n' "$name" >&2; return 1; }
	done
	count="$(grep -Ec 'str[[:space:]]+d1, \[sp,' "$TMP/float-literal-rhs-dynamicRight.disassembly" || true)"
	[[ "$count" -ge 1 ]] || { printf 'error: direct dynamicRight omitted the second parameter home\n' >&2; return 1; }
	count="$(grep -Ec 'str[[:space:]]+d0,' "$TMP/float-literal-rhs-dynamicRight.disassembly" || true)"
	[[ "$count" == 1 ]] || { printf 'error: direct dynamicRight spills its left value beyond the parameter home\n' >&2; return 1; }
	grep -Eq 'ldr[[:space:]]+d1, \[sp,' "$TMP/float-literal-rhs-dynamicRight.disassembly" || {
		printf 'error: dynamic local RHS is not loaded directly into d1\n' >&2; return 1;
	}
	grep -Eq 'bl[[:space:]].*floatLiteralRight' "$TMP/float-literal-rhs-effectfulRight.disassembly" || {
		printf 'error: effectful RHS call is missing from generic fallback\n' >&2; return 1;
	}
	printf 'float literal RHS check: literals and local reads target d1 without scratch spills; effectful RHS retains the generic fallback\n'
}

check_cached_float_left() {
	check_marked_output cached_float_left "$DIR/cached_float_left.meh" yes "" "" "" yes
	local fixture="$DIR/cached_float_left.meh" object="$TMP/cached-float-left.o" timeout nm symbols all name slice register access count spec op load_home store_home
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: cached float left check requires timeout or gtimeout\n' >&2; return 1; }
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/cached-float-left-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/cached-float-left-object.log" 2>&1; then
		cat "$TMP/cached-float-left-object.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"; symbols="$TMP/cached-float-left.symbols"; all="$TMP/cached-float-left.disassembly-all"
	"$nm" -n -g --defined-only "$object" > "$symbols"
	"$OBJDUMP" -dr "$object" > "$all"
	for name in cachedFloatLeftSubtract cachedFloatLeftDivide cachedFloatLeftGrouped cachedFloatLeftSelfRHS cachedFloatLeftIntegerRHS fallbackFloatLeftEffectfulRHS; do
		slice_object_symbol "$symbols" "$name" "$all" "$TMP/cached-float-left-$name.disassembly" || return 1
	done
	for spec in cachedFloatLeftSubtract:fsub cachedFloatLeftDivide:fdiv cachedFloatLeftGrouped:fsub cachedFloatLeftSelfRHS:fadd; do
		name="${spec%%:*}"; op="${spec#*:}"; slice="$TMP/cached-float-left-$name.disassembly"
		grep -Eq "$op[[:space:]]+d0, d16, d0" "$slice" || {
			printf 'error: %s did not preserve ordered cached-left arithmetic\n' "$name" >&2; return 1;
		}
		for register in d16 d17; do
			for access in ldr str; do
				count="$(grep -Ec "$access[[:space:]]+$register, \[sp" "$slice" || true)"
				[[ "$count" == 1 ]] || { printf 'error: %s has %s %s home accesses for %s\n' "$name" "$count" "$access" "$register" >&2; return 1; }
			done
			load_home="$(sed -nE "s/.*ldr[[:space:]]+$register, (\\[sp[^]]*\\]).*/\\1/p" "$slice")"
			store_home="$(sed -nE "s/.*str[[:space:]]+$register, (\\[sp[^]]*\\]).*/\\1/p" "$slice")"
			[[ -n "$load_home" && "$load_home" == "$store_home" ]] || {
				printf 'error: %s cached %s load/spill homes differ\n' "$name" "$register" >&2; return 1;
			}
		done
		grep -Eq 'fmov[[:space:]]+d[01], d17' "$slice" || {
			printf 'error: %s nested RHS does not read the second cached operand\n' "$name" >&2; return 1;
		}
		count="$(grep -Ec 'str[[:space:]]+d0,' "$slice" || true)"
		[[ "$count" == 2 ]] || { printf 'error: %s has %s d0 spills, expected two initialisers only\n' "$name" "$count" >&2; return 1; }
	done
	slice="$TMP/cached-float-left-cachedFloatLeftIntegerRHS.disassembly"
	grep -Eq 'scvtf[[:space:]]+d0, x0' "$slice" && grep -Eq 'fsub[[:space:]]+d0, d16, d0' "$slice" || {
		printf 'error: integer RHS did not widen before ordered cached-left subtraction\n' >&2; return 1;
	}
	slice="$TMP/cached-float-left-fallbackFloatLeftEffectfulRHS.disassembly"
	if grep -Eq '\b(d|s|v|q|h|b)(16|17|18|19)\b' "$slice"; then
		printf 'error: effectful RHS unexpectedly uses floating cache registers\n' >&2; return 1
	fi
	grep -Eq 'bl[[:space:]]' "$slice" || { printf 'error: effectful RHS call is missing\n' >&2; return 1; }
	printf 'cached float left check: ordered arithmetic uses cached operands without extra d0 spills; integer widening and effectful fallback match both backends\n'
}

check_float_local_rhs() {
	check_marked_output float_local_rhs
}

check_float_literal_half() {
	local fixture="$DIR/float_literal_half.meh" object="$TMP/float-literal-half.o" timeout nm symbols all name disassembly
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: float literal half check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output float_literal_half "$fixture" no source-runtime
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/float-literal-half-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/float-literal-half-object.build.log" 2>&1; then
		cat "$TMP/float-literal-half-object.build.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/float-literal-half-object.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/float-literal-half-object.disassembly-all"
	symbols="$TMP/float-literal-half-object.symbols"
	all="$TMP/float-literal-half-object.disassembly-all"
	for name in half halfInt halfFloat32 nestedHalf halfEffectful halfDynamic; do
		disassembly="$TMP/float-literal-half-$name.disassembly"
		slice_object_symbol "$symbols" "$name" "$all" "$disassembly" || return 1
	done
	for name in half halfInt halfFloat32 nestedHalf halfEffectful; do
		disassembly="$TMP/float-literal-half-$name.disassembly"
		grep -Eq '[[:space:]]fmul[[:space:]]+d0, d0, d1' "$disassembly" || {
			printf 'error: direct %s did not multiply by the materialised half literal\n' "$name" >&2; return 1;
		}
		grep -Eq 'fmov[[:space:]]+d1, #[[:space:]]*0\.50*([[:space:]]|$)' "$disassembly" || {
			printf 'error: direct %s did not materialise 0.5 in d1\n' "$name" >&2; return 1;
		}
		if grep -Eq '[[:space:]]fdiv[[:space:]]' "$disassembly"; then
			printf 'error: direct %s still divides by the literal 2.0\n' "$name" >&2; return 1;
		fi
	done
	grep -Eq '[[:space:]]fdiv[[:space:]]' "$TMP/float-literal-half-halfDynamic.disassembly" || {
		printf 'error: dynamic float divisor did not retain fdiv fallback\n' >&2; return 1;
	}
	printf 'float literal half check: literal division uses multiply-by-half; dynamic division retains fdiv\n'
}

check_signed_constant_division() {
	local fixture="$DIR/signed_constant_division.meh" object="$TMP/signed-constant-division.o" timeout nm symbols all name disassembly
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: signed constant division check requires timeout or gtimeout\n' >&2; return 1; }
	printf 'signed constant division ok\n' > "$TMP/signed-constant-division.expected"
	: > "$TMP/signed-constant-division.empty.stderr"
	check_marked_output signed_constant_division "$fixture" no source-runtime "$TMP/signed-constant-division.expected" "$TMP/signed-constant-division.empty.stderr"
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/signed-constant-division-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$DIR/../../stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/signed-constant-division-object.build.log" 2>&1; then
		cat "$TMP/signed-constant-division-object.build.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/signed-constant-division-object.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/signed-constant-division-object.disassembly-all"
	symbols="$TMP/signed-constant-division-object.symbols"
	all="$TMP/signed-constant-division-object.disassembly-all"
	for name in divide2 divide3 remainder2 remainder3 divide4 divide7 remainder7 divide8 divide10 divide16 divide97 remainder97 divide65521 remainder65521 divideLarge divideByOne divideByNegative divideDynamic divideUnsigned divideNarrow8 divideNarrow16 divideNested divideEffectful compoundLocal compoundGlobal compoundIndexed; do
		disassembly="$TMP/signed-constant-division-$name.disassembly"
		slice_object_symbol "$symbols" "$name" "$all" "$disassembly" || return 1
	done
	for name in divide2 divide3 remainder2 remainder3 divide4 divide7 remainder7 divide8 divide10 divide16 divide97 remainder97 divide65521 remainder65521 divideLarge; do
		if grep -Eq '[[:space:]]sdiv[[:space:]]' "$TMP/signed-constant-division-$name.disassembly"; then
			printf 'error: direct %s still uses signed division\n' "$name" >&2; return 1
		fi
	done
	for name in divide2 divide8 divide16; do
		grep -Eq '[[:space:]]asr[[:space:]]' "$TMP/signed-constant-division-$name.disassembly" || {
			printf 'error: direct %s did not use signed power-of-two quotient correction\n' "$name" >&2; return 1;
		}
	done
	for name in divide3 divide7 divide97 divide65521 divideLarge; do
		grep -Eq '[[:space:]]smulh[[:space:]]' "$TMP/signed-constant-division-$name.disassembly" || {
			printf 'error: direct %s did not use a signed high-half multiply\n' "$name" >&2; return 1;
		}
	done
	for name in remainder3 remainder7 remainder97 remainder65521; do
		grep -Eq '[[:space:]]msub[[:space:]]' "$TMP/signed-constant-division-$name.disassembly" || {
			printf 'error: direct %s did not form the remainder with multiply-subtract\n' "$name" >&2; return 1;
		}
	done
	grep -Eq '[[:space:]]sdiv[[:space:]]' "$TMP/signed-constant-division-divideDynamic.disassembly" || {
		printf 'error: dynamic signed division did not retain the sdiv fallback\n' >&2; return 1;
	}
	grep -Eq '[[:space:]]sdiv[[:space:]]' "$TMP/signed-constant-division-divideByNegative.disassembly" || {
		printf 'error: negative divisor did not retain the signed division fallback\n' >&2; return 1;
	}
	grep -Eq '[[:space:]]udiv[[:space:]]' "$TMP/signed-constant-division-divideUnsigned.disassembly" || {
		printf 'error: unsigned division did not retain the udiv fallback\n' >&2; return 1;
	}
	for name in compoundLocal compoundGlobal compoundIndexed; do
		if grep -Eq '[[:space:]]sdiv[[:space:]]' "$TMP/signed-constant-division-$name.disassembly"; then
			printf 'error: direct %s compound constant division still uses signed division\n' "$name" >&2; return 1
		fi
	done
	printf 'signed constant division check: positive literals use corrected shifts or magic multiply; dynamic, negative and unsigned divisors retain fallback\n'
}

check_boolean_output() {
	local fixture="$DIR/booleans.meh" backend backend_lower executable rc
	printf 'boolean ABI ok\n' > "$TMP/booleans.expected"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/booleans-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/booleans-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/booleans-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/booleans-$backend.stdout" 2> "$TMP/booleans-$backend.stderr"; rc=$?; set -e
		cmp -s "$TMP/booleans.expected" "$TMP/booleans-$backend.stdout" || {
			printf 'error: %s boolean output differs from expected bytes\n' "$backend" >&2; return 1;
		}
		[[ ! -s "$TMP/booleans-$backend.stderr" ]] || { printf 'error: %s wrote unexpected boolean diagnostics\n' "$backend" >&2; return 1; }
		(( rc == 0 )) || { printf 'error: %s returned %d for the boolean fixture\n' "$backend" "$rc" >&2; return 1; }
	done
	cmp -s "$TMP/booleans-direct.stdout" "$TMP/booleans-llvm.stdout" || {
		printf 'error: direct and LLVM boolean stdout differs\n' >&2; return 1;
	}
	cmp -s "$TMP/booleans-direct.stderr" "$TMP/booleans-LLVM.stderr" || {
		printf 'error: direct and LLVM boolean stderr differs\n' >&2; return 1;
	}
	printf 'boolean check: direct and LLVM match bool ABI, locals, assignment, logic and short-circuiting\n'
}

check_local_immediate_compound() {
	local fixture="$DIR/local_immediate_compound.meh" backend executable timeout rc object="$TMP/local-immediate-compound.o"
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: immediate-compound check requires timeout or gtimeout\n' >&2; return 1; }
	printf '199999990034453\n' > "$TMP/local-immediate-compound.expected"
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$TMP/local-immediate-compound-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --force > "$TMP/local-immediate-compound-object.build.log" 2>&1; then
		cat "$TMP/local-immediate-compound-object.build.log" >&2; return 1
	fi
	"$OBJDUMP" -d "$object" > "$TMP/local-immediate-compound-object.disassembly"
	# A leaf using x19 still needs a callee-save frame. Check omission on a
	# scalar leaf that needs no preserved registers, retaining step's arithmetic.
	"$OBJDUMP" -d --disassemble-symbols=_immediateLeaf "$object" > "$TMP/local-immediate-compound-leaf.disassembly"
	grep -Eq '<_immediateLeaf>:' "$TMP/local-immediate-compound-leaf.disassembly" || {
		printf 'error: direct leaf function is missing from disassembly\n' >&2; return 1;
	}
	if grep -Eq '(str|ldr|stp|ldp)[[:space:]]+x(29|30),' "$TMP/local-immediate-compound-leaf.disassembly"; then
		printf 'error: direct leaf function saves or restores frame/link registers\n' >&2; return 1;
	fi
	"$OBJDUMP" -d --disassemble-symbols=_meh.user.main "$object" > "$TMP/local-immediate-compound-main.disassembly"
	grep -Eq 'str[[:space:]]+x29,' "$TMP/local-immediate-compound-main.disassembly" &&
		grep -Eq 'str[[:space:]]+x30,' "$TMP/local-immediate-compound-main.disassembly" || {
		printf 'error: direct non-leaf function does not save frame/link registers\n' >&2; return 1;
	}
	grep -Eq 'add[[:space:]]+x0, x9, #0x1' "$TMP/local-immediate-compound-object.disassembly" || {
		printf 'error: direct output does not use an immediate local increment\n' >&2; return 1;
	}
	grep -Eq 'b\.ge[[:space:]]' "$TMP/local-immediate-compound-object.disassembly" || {
		printf 'error: direct loop guard does not branch on its integer comparison\n' >&2; return 1;
	}
	if grep -Eq 'cmp[[:space:]]+x0, #0(x0)?([[:space:]]|$)' "$TMP/local-immediate-compound-object.disassembly"; then
		printf 'error: nonzero literal divisor retains a per-iteration zero check\n' >&2; return 1;
	fi
	awk '
		/mov[[:space:]]+x0, #0x1f/ { if (previous ~ /str[[:space:]]+x0, \[sp,/) bad=1; saw_mul=1 }
		/mov[[:space:]]+x0, #0xfff1/ { if (previous ~ /str[[:space:]]+x0, \[sp,/) bad=1; saw_rem=1 }
		{ previous=$0 }
		END { exit !(saw_mul && saw_rem && !bad) }
	' "$TMP/local-immediate-compound-object.disassembly" || {
		printf 'error: direct integer literal operands still use stack staging\n' >&2; return 1;
	}
	grep -Eq 'madd[[:space:]]+x0, x9, x10, x0' "$TMP/local-immediate-compound-object.disassembly" || {
		printf 'error: direct local multiply-add does not use one instruction\n' >&2; return 1;
	}
	awk '
		/b\.ge[[:space:]]/ { in_loop=1; saw_arg=0; staged=0; next }
		in_loop && /(ldr|mov)[[:space:]]+x1,/ { saw_arg=1 }
		in_loop && /str[[:space:]]/ { staged=1 }
		in_loop && /bl[[:space:]]/ { if (saw_arg && !staged) found=1; in_loop=0 }
		END { exit !found }
	' "$TMP/local-immediate-compound-object.disassembly" || {
		printf 'error: direct local integer call argument is not loaded into its ABI register\n' >&2; return 1;
	}
	for backend in direct llvm; do
		executable="$TMP/local-immediate-compound-$backend"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/local-immediate-compound-direct-cache" \
				"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$executable" --force > "$TMP/local-immediate-compound-$backend.build.log" 2>&1
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/local-immediate-compound-llvm-cache" \
				"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$executable" --force > "$TMP/local-immediate-compound-$backend.build.log" 2>&1
		fi || { cat "$TMP/local-immediate-compound-$backend.build.log" >&2; return 1; }
		if "$timeout" -k 5 10 "$executable" > "$TMP/local-immediate-compound-$backend.stdout" 2> "$TMP/local-immediate-compound-$backend.stderr"; then rc=0; else rc=$?; fi
		printf '%s\n' "$rc" > "$TMP/local-immediate-compound-$backend.status"
		if [[ "$rc" != 0 ]]; then
			printf 'error: %s immediate-compound fixture failed (status %s)\n' "$backend" "$rc" >&2; return 1
		fi
		cmp -s "$TMP/local-immediate-compound.expected" "$TMP/local-immediate-compound-$backend.stdout" || return 1
		[[ ! -s "$TMP/local-immediate-compound-$backend.stderr" ]] || return 1
	done
	cmp -s "$TMP/local-immediate-compound-direct.stdout" "$TMP/local-immediate-compound-llvm.stdout" || return 1
	printf 'local arithmetic, comparison-branch and call-argument checks: direct and LLVM outputs match\n'
}

check_numeric() {
	local label="$1" fixture="$2" expected="$3" work="$TMP/$1-checks" result backend suffix timeout
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: numeric checks require timeout or gtimeout\n' >&2; return 1; }
	mkdir -p "$work"
	for backend in darwin-arm64 llvm; do
		if ! MEH_BACKEND="${backend#darwin-arm64}" MEH_CACHE_DIR="$work/$backend-cache" \
			"$timeout" -k 10 60 "$MEHC" build "$fixture" -o "$work/$backend" --force > "$work/$backend.build.log" 2>&1; then
			cat "$work/$backend.build.log" >&2; return 1
		fi
		set +e
		"$timeout" -k 2 10 "$work/$backend" > "$work/$backend.stdout" 2> "$work/$backend.stderr"
		result=$?
		set -e
		printf '%s\n' "$result" > "$work/$backend.status"
		if (( result != expected )) || [[ -s "$work/$backend.stdout" || -s "$work/$backend.stderr" ]]; then
			cat "$work/$backend.stdout" "$work/$backend.stderr" >&2
			printf 'error: %s entry returned %d, expected %d with empty output\n' "$backend" "$result" "$expected" >&2; return 1
		fi
	done
	for suffix in stdout stderr status; do cmp -s "$work/darwin-arm64.$suffix" "$work/llvm.$suffix" || return 1; done
	printf 'numeric check: %s returns %d with matching streams on both backends\n' "$label" "$expected"
}

check_literal_output() {
	local fixture="$DIR/literal_output.meh" backend executable rc backend_lower
	printf 'plain line\n\n\n 100%% readyvalues: 42 true text 3.5\ndynamic\nleft right\n' > "$TMP/expected.stdout"
	printf 'error plain line\n\n\n 100%% readyvalues: -7 false\n' > "$TMP/expected.stderr"
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/literal-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/literal-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/literal-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
		fi
		set +e; "$executable" > "$TMP/$backend.stdout" 2> "$TMP/$backend.stderr"; rc=$?; set -e
		cmp -s "$TMP/expected.stdout" "$TMP/$backend.stdout" || { printf 'error: %s stdout differs from fixture bytes\n' "$backend" >&2; return 1; }
		cmp -s "$TMP/expected.stderr" "$TMP/$backend.stderr" || { printf 'error: %s stderr differs from fixture bytes\n' "$backend" >&2; return 1; }
		(( rc == 0 )) || { printf 'error: %s returned %d, expected 0\n' "$backend" "$rc" >&2; return 1; }
	done
	printf 'literal output check: direct and LLVM match exact stdout, stderr, and exit status 0\n'
}

check_operator_output() {
	local fixture="$DIR/operators.meh" backend backend_lower executable rc
	cat > "$TMP/operators.expected" <<'EOF'
signed <
signed <=
signed >
signed >=
signed !=
signed ==
positive division
negative division truncates toward zero
negative divisor
negative remainder
positive remainder
EOF
	for backend in direct LLVM; do
		backend_lower="$(printf '%s' "$backend" | tr '[:upper:]' '[:lower:]')"
		executable="$TMP/operators-$backend_lower"
		if [[ "$backend" == direct ]]; then
			MEH_BACKEND= MEH_CACHE_DIR="$TMP/operators-direct-cache" \
				"$MEHC" build "$fixture" -o "$executable" --force --runtime full \
				--static-runtime --static-stdlib --stdlib "$DIR/../../stdlib"
		else
			MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/operators-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force \
				--runtime full --static-runtime --static-stdlib --stdlib "$DIR/../../stdlib"
		fi
		set +e; "$executable" > "$TMP/operators-$backend.stdout" 2> "$TMP/operators-$backend.stderr"; rc=$?; set -e
		cmp -s "$TMP/operators.expected" "$TMP/operators-$backend.stdout" || {
			printf 'error: %s signed operator output differs from expected bytes\n' "$backend" >&2; return 1;
		}
		[[ ! -s "$TMP/operators-$backend.stderr" ]] || { printf 'error: %s wrote unexpected operator diagnostics\n' "$backend" >&2; return 1; }
		(( rc == 0 )) || { printf 'error: %s returned %d for the operator fixture\n' "$backend" "$rc" >&2; return 1; }
	done
	cmp -s "$TMP/operators-direct.stdout" "$TMP/operators-LLVM.stdout" || {
		printf 'error: direct and LLVM operator output differs\n' >&2; return 1;
	}
	printf 'operator check: direct and LLVM match signed comparisons, division and remainder output\n'
}

check_stack_arguments() {
	local label fixture backend executable rc
	for label in 9 17; do
		fixture="$DIR/stack_args_$label.meh"
		for backend in direct LLVM; do
			executable="$TMP/stack-$label-$backend"
			if [[ "$backend" == direct ]]; then
				MEH_BACKEND= MEH_CACHE_DIR="$TMP/stack-$label-direct-cache" \
					"$MEHC" build "$fixture" -o "$executable" --force
			else
				MEH_BACKEND=llvm MEH_CACHE_DIR="$TMP/stack-$label-llvm-cache" "$MEHC" build "$fixture" -o "$executable" --force
			fi
			set +e; "$executable" > "$TMP/stack-$label-$backend.stdout" 2> "$TMP/stack-$label-$backend.stderr"; rc=$?; set -e
			printf '%s\n' "$rc" > "$TMP/stack-$label-$backend.status"
		done
		for suffix in stdout stderr status; do
			cmp -s "$TMP/stack-$label-direct.$suffix" "$TMP/stack-$label-LLVM.$suffix" || {
				printf 'error: direct and LLVM differ for the %s-argument fixture (%s)\n' "$label" "$suffix" >&2; return 1;
			}
		done
		[[ "$(cat "$TMP/stack-$label-direct.status")" == 0 ]] || {
			printf 'error: %s-argument fixture returned a failure status\n' "$label" >&2; return 1;
		}
	done
	printf 'stack argument check: direct and LLVM match 9- and 17-argument mixed scalar calls, nested calls and exact process output\n'
}

check_raw_clz() {
	bash "$DIR/../../tests/toolchain/darwin_arm64_raw_clz_test.sh" "$MEHC" "$DIR/../../stdlib"
}
