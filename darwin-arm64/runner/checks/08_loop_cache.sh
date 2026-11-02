# These stack-home checks precede local allocation and share one fixture build.
prepare_loop_cache_fixture() {
	[[ ! -f "$TMP/loop-cache-ready" ]] || return 0
	local fixture="$DIR/loop_induction_cache.meh" object="$TMP/loop-cache.o" timeout nm name
	timeout="$(command -v timeout || command -v gtimeout || true)"
	[[ -n "$timeout" ]] || { printf 'error: loop cache check requires timeout or gtimeout\n' >&2; return 1; }
	check_marked_output loop_induction_cache "$fixture" no source-runtime
	if ! MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_ARM64_PIPELINE=stack MEH_CACHE_DIR="$TMP/loop-cache-object-cache" \
		"$timeout" -k 5 60 "$MEHC" build "$fixture" -o "$object" --stdlib "$MEH_COMPILER_ROOT/stdlib" \
		--static-runtime --static-stdlib --force > "$TMP/loop-cache-object.build.log" 2>&1; then
		cat "$TMP/loop-cache-object.build.log" >&2; return 1
	fi
	nm="$(tool llvm-nm)"
	"$nm" -n -g --defined-only "$object" > "$TMP/loop-cache.symbols"
	"$OBJDUMP" -dr "$object" > "$TMP/loop-cache.disassembly"
	for name in cachedLoop cachedZeroLoop cachedSequential fallbackBodyCall fallbackIndexWrite fallbackStride fallbackNested fallbackReturn fallbackDefer cachedLoopState cachedSequentialState fallbackFiveStateTargets fallbackShadowedState; do
		slice_object_symbol "$TMP/loop-cache.symbols" "$name" "$TMP/loop-cache.disassembly" "$TMP/loop-cache-$name.disassembly" || return 1
	done
	perl "$DIR/runner/loop-cache-homes.pl" --self-test "$TMP/loop-cache-cachedLoop.disassembly" || return 1
	: > "$TMP/loop-cache-ready"
}

check_loop_counter_after() {
	check_marked_output loop_counter_after "$DIR/loop_counter_after.meh" no source-runtime "" "" yes
}

check_loop_induction_cache() {
	local name disassembly
	prepare_loop_cache_fixture || return 1
	for name in cachedLoop cachedZeroLoop cachedSequential; do
		disassembly="$TMP/loop-cache-$name.disassembly"
		perl "$DIR/runner/loop-cache-homes.pl" "$disassembly" x11 || return 1
		grep -Eq 'mov[[:space:]]+x(0|9), x11' "$disassembly" || {
			printf 'error: direct %s does not consume the cached induction register\n' "$name" >&2; return 1;
		}
	done
	for name in fallbackBodyCall fallbackIndexWrite fallbackStride fallbackNested fallbackReturn fallbackDefer; do
		if grep -Eq 'add[[:space:]]+x11, x11, #' "$TMP/loop-cache-$name.disassembly"; then
			printf 'error: ineligible direct %s unexpectedly used the x11 induction update\n' "$name" >&2; return 1;
		fi
	done
	printf 'loop induction cache check: unit-stride x11 transfers preserve their homes and shared exits; calls, indexed writes, stride changes, nesting, returns and defer fall back\n'
}

check_loop_state_cache() {
	local name disassembly
	prepare_loop_cache_fixture || return 1
	for name in cachedLoopState cachedSequentialState; do
		perl "$DIR/runner/loop-cache-homes.pl" "$TMP/loop-cache-$name.disassembly" x11,x12,x13 || return 1
	done
	disassembly="$TMP/loop-cache-cachedLoopState.disassembly"
	for name in x12 x13; do
		grep -Eq "mov[[:space:]]+$name, x0" "$disassembly" || {
			printf 'error: direct cachedLoopState did not mutate cached register %s\n' "$name" >&2; return 1;
		}
	done
	perl "$DIR/runner/loop-cache-homes.pl" "$TMP/loop-cache-fallbackFiveStateTargets.disassembly" x11,x12,x13,x14,x15 stack-target || return 1
	if grep -Eq 'ldr[[:space:]]+x16, \[sp|str[[:space:]]+x16, \[sp' "$TMP/loop-cache-fallbackFiveStateTargets.disassembly"; then
		printf 'error: direct fallbackFiveStateTargets allocated beyond four cached state targets\n' >&2; return 1
	fi
	if grep -Eq 'mov[[:space:]]+x12, x0' "$TMP/loop-cache-fallbackShadowedState.disassembly"; then
		printf 'error: direct fallbackShadowedState cached a shadowed local against its parent home\n' >&2; return 1;
	fi
	printf 'loop state cache check: cached state has no recurrent home accesses; sequential loops, excess targets and shadowed names retain their contracts\n'
}
