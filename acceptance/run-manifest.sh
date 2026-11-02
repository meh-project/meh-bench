#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# The manifests deliberately cover a subset of acceptance; see README.md.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
SUITE="${1:-}"
shift || true
case "$SUITE" in direct|llvm) ;; *) printf 'error: expected direct or llvm suite\n' >&2; exit 2 ;; esac
MANIFEST="$DIR/$SUITE.tsv"
HOST_PLATFORM="$(uname -s | tr '[:upper:]' '[:lower:]')"
HOST_ARCH="$(uname -m)"
[[ "$HOST_ARCH" != aarch64 ]] || HOST_ARCH=arm64
PLATFORMS="$HOST_PLATFORM"
ARCHES="$HOST_ARCH"
TEST=''
FROM=''
LIST=0
CHECKPOINT="${MEH_ACCEPTANCE_CHECKPOINT:-}"
fail() { printf 'error: %s\n' "$*" >&2; exit 2; }
usage() {
	cat <<'HELP'
Usage: run-{direct,llvm}.sh [--list] [--test ID | --from ID]
       [--platform OS[,OS...]] [--arch ARCH[,ARCH...]] [--checkpoint FILE]

Defaults select only the host target. A foreign target requires a manifest row
explicitly marked cross; the initial manifests contain no cross-target tests.
Checkpoints are optional and record successful IDs. Use skip:ID after their
fingerprint header for a manual restart. --from starts at ID inclusively.
These partial suites do not certify full backend acceptance.
HELP
}
while (( $# )); do
	case "$1" in
		--list) LIST=1; shift ;;
		--help|-h) usage; exit 0 ;;
		--test|--from|--platform|--arch|--checkpoint)
			(( $# >= 2 )) && [[ -n "$2" && "$2" != --* ]] || fail "$1 requires a value"
			case "$1" in
				--test) TEST="$2" ;;
				--from) FROM="$2" ;;
				--platform) PLATFORMS="$2" ;;
				--arch) ARCHES="$2" ;;
				--checkpoint) CHECKPOINT="$2" ;;
			esac
			shift 2 ;;
		*) fail "unknown option: $1" ;;
	esac
done
[[ -z "$TEST" || -z "$FROM" ]] || fail '--test and --from cannot be combined'
# Canonical names are explicit; do not infer a foreign target from a test name.
PLATFORMS="$(printf '%s' "$PLATFORMS" | tr '[:upper:]' '[:lower:]')"
ARCHES="$(printf '%s' "$ARCHES" | sed 's/aarch64/arm64/g')"
[[ "$PLATFORMS" =~ ^[a-z0-9_-]+(,[a-z0-9_-]+)*$ ]] || fail 'invalid platform list'
[[ "$ARCHES" =~ ^[a-z0-9_-]+(,[a-z0-9_-]+)*$ ]] || fail 'invalid architecture list'
contains() { case ",$1," in *",$2,"*) return 0 ;; *) return 1 ;; esac; }
# Validate before executing anything, including manually edited manifests.
awk -F '\t' '
	/^#/ || NF == 0 { next }
	NF != 8 || $1 !~ /^[a-z][a-z0-9_-]*$/ || seen[$1]++ ||
	$5 !~ /^(host|cross)$/ || $6 !~ /^[1-9][0-9]*$/ ||
	$7 !~ /^(darwin-check|bare-output|external-runtime|meh-test|meh-reject|meh-run-leakcheck|raw-string-slots|llvm-tuple-regression|llvm-cancellation-regression)$/ {
		print "error: invalid or duplicate manifest row " FNR > "/dev/stderr"; bad=1
	}
	END { exit bad }
' "$MANIFEST" || exit 2
ROWS=()
IDS=()
STARTED=0
[[ -n "$FROM" ]] || STARTED=1
while IFS=$'\t' read -r id platform arch backends scope seconds kind entry; do
	[[ -n "$id" && "$id" != \#* ]] || continue
	contains "$PLATFORMS" "$platform" && contains "$ARCHES" "$arch" || continue
	[[ "$scope" == cross || "$platform:$arch" == "$HOST_PLATFORM:$HOST_ARCH" ]] || continue
	if [[ -n "$TEST" && "$id" != "$TEST" ]]; then continue; fi
	if [[ "$id" == "$FROM" ]]; then STARTED=1; fi
	(( STARTED )) || continue
	ROWS+=("$id"$'\t'"$platform"$'\t'"$arch"$'\t'"$backends"$'\t'"$scope"$'\t'"$seconds"$'\t'"$kind"$'\t'"$entry")
	IDS+=("$id")
done < "$MANIFEST"
# Every requested target must have explicit coverage. Never silently fall back.
for platform in ${PLATFORMS//,/ }; do
	for arch in ${ARCHES//,/ }; do
		available=0
		while IFS=$'\t' read -r id row_platform row_arch backends scope seconds kind entry; do
			if [[ "$row_platform:$row_arch" == "$platform:$arch" ]] &&
				[[ "$scope" == cross || "$platform:$arch" == "$HOST_PLATFORM:$HOST_ARCH" ]]; then available=1; break; fi
		done < "$MANIFEST"
		(( available )) || fail "target $platform/$arch unavailable in the $SUITE manifest on $HOST_PLATFORM/$HOST_ARCH; no cross-target unit is registered"
	done
done
(( ${#ROWS[@]} )) || fail "no tests selected (unknown or unavailable --test/--from ID)"
if (( LIST )); then
	printf '# id\tplatform\tarch\tbackends\tscope\ttimeout_seconds\tkind\tentry\n'
	printf '%s\n' "${ROWS[@]}"
	exit 0
fi
MEHC="${MEHC:-$(command -v mehc || true)}"
[[ -n "$MEHC" ]] || fail 'mehc not found; set MEHC'
if [[ "$MEHC" != */* ]]; then MEHC="$(command -v "$MEHC" || true)"; fi
[[ "$MEHC" == /* ]] || MEHC="$PWD/$MEHC"
[[ -x "$MEHC" ]] || fail "compiler is not executable: $MEHC"
export MEHC
MEH_CACHE_DIR="${MEH_CACHE_DIR:-${TMPDIR:-/tmp}/meh-acceptance-$SUITE-$HOST_PLATFORM-$HOST_ARCH}"
mkdir -p "$MEH_CACHE_DIR" || fail "cannot create acceptance cache: $MEH_CACHE_DIR"
export MEH_CACHE_DIR
TIMEOUT="$(command -v gtimeout || command -v timeout || true)"
[[ -n "$TIMEOUT" ]] || fail 'timeout or gtimeout is required'
# Include current file contents, not just HEAD: dirty and untracked sources matter.
fingerprint() {
	{
		printf '%s\n' "$SUITE" "$HOST_PLATFORM:$HOST_ARCH" "$PLATFORMS" "$ARCHES"
		printf '%s\n' "${MEH_TEST_STDLIB:-}" "${MEH_LLVM_PREFIX:-}" "${DYLD_LIBRARY_PATH:-}"
		shasum -a 256 "$MEHC"
		bench_source_identity
	} | shasum -a 256 | awk '{print $1}'
}

DONE=(__none__)
if [[ -n "$CHECKPOINT" ]]; then
	[[ "$CHECKPOINT" == /* ]] || CHECKPOINT="$PWD/$CHECKPOINT"
	mkdir -p "$(dirname "$CHECKPOINT")"
	FINGERPRINT="$(fingerprint)"
	if [[ "$(head -n 1 "$CHECKPOINT" 2>/dev/null || true)" != "fingerprint:$FINGERPRINT" ]]; then
		printf 'fingerprint:%s\n' "$FINGERPRINT" > "$CHECKPOINT"
		printf 'checkpoint: reset because compiler, sources or configuration changed\n'
	fi
	while IFS= read -r record; do DONE+=("$record"); done < <(tail -n +2 "$CHECKPOINT")
fi
is_done() {
	local record
	for record in "${DONE[@]}"; do [[ "$record" == "done:$1" || "$record" == "skip:$1" ]] && return 0; done
	return 1
}
run_unit() {
	local kind="$1" entry="$2" seconds="$3"
	case "$kind" in
		darwin-check)
			[[ "$entry" =~ ^check_[a-zA-Z0-9_]+$ ]] || fail "invalid driver entry: $entry"
			# The outer runner owns checkpoints; old driver checkpoints use other IDs.
			MEH_CHECKPOINT_FILE= MEH_SKIP_BENCHMARKS=1 "$TIMEOUT" -k 10 "$seconds" bash "$MEH_BENCH_ROOT/darwin-arm64/run.sh" "$entry" ;;
		bare-output)
			[[ "$entry" == check_bare_collection_output ]] || fail 'invalid bare output entry'
			MEH_OUTPUT_BACKENDS=llvm "$TIMEOUT" -k 10 "$seconds" bash "$MEH_BENCH_ROOT/darwin-arm64/check_bare_collection_output.sh" ;;
		external-runtime)
			[[ "$entry" == llvm_external_runtime_interface_dealloc ]] || fail 'invalid external runtime entry'
			"$TIMEOUT" -k 10 "$seconds" sh "$ROOT/tests/toolchain/llvm_external_runtime_interface_dealloc_test.sh" "$MEHC" "$ROOT/stdlib" ;;
		meh-test)
			[[ "$entry" =~ ^tests/[a-zA-Z0-9_./-]+\.meh$ && "$entry" != *..* ]] || fail "invalid Meh test entry: $entry"
			local backend=llvm
			[[ "$SUITE" != direct ]] || backend=darwin-arm64
			MEH_BACKEND="${backend#darwin-arm64}" "$TIMEOUT" -k 10 "$seconds" "$MEHC" test \
				--stdlib "$ROOT/stdlib" --static-runtime --static-stdlib "$ROOT/$entry" ;;
		meh-reject)
			[[ "$entry" == *'|'* ]] || fail 'meh-reject entry must include fixture|diagnostic'
			local fixture="${entry%%|*}" diagnostic="${entry#*|}" backend output log
			[[ "$fixture" =~ ^(bench|tests)/[a-zA-Z0-9_./-]+\.meh$ && "$fixture" != *..* &&
				-n "$diagnostic" && "$diagnostic" != *'|'* ]] || fail 'invalid meh-reject entry'
			backend=llvm
			[[ "$SUITE" != direct ]] || backend=darwin-arm64
			output="$MEH_CACHE_DIR/reject-$id-$backend"
			log="$MEH_CACHE_DIR/reject-$id-$backend.log"
			if MEH_BACKEND="${backend#darwin-arm64}" "$TIMEOUT" -k 10 "$seconds" "$MEHC" build "$ROOT/$fixture" \
				-o "$output" --force --stdlib "$ROOT/stdlib" --static-runtime --static-stdlib >"$log" 2>&1; then
				fail "adversarial fixture unexpectedly compiled: $id"
			fi
			if [[ -e "$output" ]] || ! grep -Fq "$ROOT/$fixture:" "$log" || ! grep -Fq "$diagnostic" "$log"; then
				cat "$log" >&2
				fail "adversarial fixture lacked its source-labelled diagnostic: $id"
			fi ;;
		llvm-tuple-regression)
			[[ "$SUITE" == llvm ]] || fail 'LLVM tuple regressions belong in the LLVM manifest'
			case "$entry" in
				map_tuple_values)
					MEH_MAP_TUPLE_BACKENDS=llvm MEH_MAP_TUPLE_SANITIZERS='none address' \
						"$TIMEOUT" -k 10 "$seconds" sh "$ROOT/tests/toolchain/map_tuple_values_test.sh" \
						"$MEHC" "$ROOT/stdlib" ;;
				channel_tuple_values)
					MEH_CHANNEL_TUPLE_DIRECT=0 "$TIMEOUT" -k 10 "$seconds" sh \
						"$ROOT/tests/toolchain/channel_tuple_values_test.sh" "$MEHC" "$ROOT/stdlib" ;;
				*) fail "invalid LLVM tuple regression: $entry" ;;
			esac ;;
		llvm-cancellation-regression)
			[[ "$SUITE" == llvm ]] || fail 'LLVM cancellation regressions belong in the LLVM manifest'
			case "$entry" in
				cancelled_frame_ownership)
					MEH_CANCELLED_FRAME_BACKENDS=llvm MEH_CANCELLED_FRAME_SANITIZERS='none address' \
						"$TIMEOUT" -k 10 "$seconds" bash \
						"$MEH_BENCH_ROOT/darwin-arm64/cancelled_frame_ownership/check.sh" ;;
				channel_cancellation_ownership)
					MEH_CHANNEL_CANCELLATION_BACKENDS=llvm MEH_CHANNEL_CANCELLATION_SANITIZERS='none address' \
						"$TIMEOUT" -k 10 "$seconds" bash \
						"$MEH_BENCH_ROOT/darwin-arm64/check_channel_cancellation_ownership.sh" ;;
				*) fail "invalid LLVM cancellation regression: $entry" ;;
			esac ;;
		meh-run-leakcheck)
			[[ "$entry" == tests/toolchain/varargs_managed.meh ]] || fail "invalid leakcheck fixture: $entry"
			local backend=llvm output binary
			[[ "$SUITE" != direct ]] || backend=darwin-arm64
			binary="$MEH_CACHE_DIR/varargs-managed-$backend"
			[[ "$binary" == /* ]] || binary="$PWD/$binary"
			output="$(mktemp "${TMPDIR:-/tmp}/meh-acceptance-leakcheck.XXXXXX")"
			if ! MEH_BACKEND="${backend#darwin-arm64}" "$TIMEOUT" -k 10 "$seconds" "$MEHC" run \
				--leakcheck --runtime full --static-runtime --static-stdlib -o "$binary" \
				--stdlib "$ROOT/stdlib" "$ROOT/$entry" >"$output" 2>&1; then
				cat "$output" >&2
				rm -f "$output"
				return 1
			fi
			if ! grep -Fq 'ok managed variadics (10 checks)' "$output" ||
				! grep -Fxq 'meh leak report: 0 object(s) never freed (0 bytes total)' "$output"; then
				cat "$output" >&2
				rm -f "$output"
				fail 'managed variadic output or leak report did not match'
			fi
			rm -f "$output" ;;
		raw-string-slots)
			[[ "$entry" == darwin-arm64-raw-string-slots && "$SUITE" == direct ]] || fail 'invalid raw string-slot check'
			"$TIMEOUT" -k 10 "$seconds" sh "$ROOT/tests/toolchain/darwin_arm64_raw_string_slots_test.sh" "$MEHC" "$ROOT/stdlib" ;;
	esac
}
printf '%s suite: partial acceptance coverage (%s selected units)\n' "$SUITE" "${#ROWS[@]}"
for row in "${ROWS[@]}"; do
	IFS=$'\t' read -r id platform arch backends scope seconds kind entry <<< "$row"
	if is_done "$id"; then printf 'checkpoint: skipped %s\n' "$id"; continue; fi
	printf 'running %s (%s, %s/%s, timeout %ss)\n' "$id" "$backends" "$platform" "$arch" "$seconds"
	# Invoke directly under errexit: placing this function in an if would disable
	# errexit inside legacy shell checks and could turn a failure into a pass.
	run_unit "$kind" "$entry" "$seconds"
	if [[ -n "$CHECKPOINT" ]]; then printf 'done:%s\n' "$id" >> "$CHECKPOINT"; fi
	printf 'passed %s\n' "$id"
done
