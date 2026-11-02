#!/bin/bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-$(command -v mehc || true)}"
TRIPLE=arm64-apple-macosx
SAMPLES=5
TMP="$(mktemp -d "${TMPDIR:-/tmp}/meh-darwin-arm64-bench.XXXXXX")"
cleanup_tmp() {
	local rc=$?
	if (( rc == 0 )); then
		rm -rf "$TMP"
	else
		printf 'preserving failed Darwin/arm64 check artifacts: %s (exit %s)\n' "$TMP" "$rc" >&2
	fi
}
trap cleanup_tmp EXIT

if [[ -z "$MEHC" ]]; then
	printf 'error: mehc not found; set MEHC to the compiler executable\n' >&2
	exit 1
fi
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
	printf 'error: this benchmark requires a Darwin/arm64 host\n' >&2
	exit 1
fi

# /usr/bin/env can strip DYLD_LIBRARY_PATH on Darwin. Re-add it explicitly
# after removing the per-program leak setting so compilers see checkout libs.
driver_env() {
	/usr/bin/env -u MEH_LEAK DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH:-}" "$@"
}

tool() {
	local name="$1" prefix candidate
	local env_name="$(printf '%s' "$name" | tr '[:lower:]-+' '[:upper:]_XX')"
	local requested="${!env_name:-}"
	if [[ -n "$requested" ]]; then printf '%s\n' "$requested"; return; fi
	for prefix in "${MEH_LLVM_PREFIX:-}" /opt/homebrew/opt/llvm /usr/local/opt/llvm; do
		[[ -n "$prefix" ]] || continue
		candidate="$prefix/bin/$name"
		if [[ -x "$candidate" ]]; then printf '%s\n' "$candidate"; return; fi
	done
	command -v "$name"
}

now_ns() {
	gdate +%s%N
}

OPT="$(tool opt)"
LLC="$(tool llc)"
LLVM_MC="$(tool llvm-mc)"
OBJDUMP="$(tool llvm-objdump)"
CLANG="$(tool clang)"

process_rss() {
	local root="$1"
	ps -axo pid=,ppid=,rss= | awk -v root="$root" '
		{ parent[$1]=$2; rss[$1]=$3 * 1024 }
		function sum(pid, total, child) {
			total = rss[pid]
			for (child in parent) if (parent[child] == pid) total += sum(child)
			return total
		}
		END { print sum(root) + 0 }
	'
}

run_pipeline() {
	local kind="$1" fixture="$2" trial="$3"
	if [[ "$kind" == direct ]]; then
		MEH_BACKEND= MEH_BACKEND_OBJECT_ONLY=1 MEH_CACHE_DIR="$trial/cache" \
			"$MEHC" build "$fixture" -o "$trial/main.o" --force
	else
		MEH_CACHE_DIR="$trial/cache" "$MEHC" emit-ir "$fixture" -o "$trial/main.ll" --force
		"$OPT" '--passes=globaldce,default<O2>' "$trial/main.ll" -o "$trial/main.bc"
		"$LLC" -filetype=obj -O2 -relocation-model=pic "--mtriple=$TRIPLE" \
			"$trial/main.bc" -o "$trial/main.o"
	fi
}

sample() {
	local kind="$1" fixture="$2" trial="$3" start end peak current pid rc
	mkdir -p "$trial"
	start="$(now_ns)"
	run_pipeline "$kind" "$fixture" "$trial" > "$trial/output.log" 2>&1 & pid=$!
	peak=0
	while kill -0 "$pid" 2>/dev/null; do
		current="$(process_rss "$pid")"
		(( current > peak )) && peak="$current"
		sleep 0.01
	done
	set +e
	wait "$pid"
	rc=$?
	set -e
	if (( rc != 0 )); then
		cat "$trial/output.log" >&2
		printf 'error: %s pipeline failed for %s\n' "$kind" "$fixture" >&2
		return 1
	fi
	end="$(now_ns)"
	(( peak > 0 )) || { printf 'error: process RSS was not sampled\n' >&2; return 1; }
	SAMPLE_MS="$(awk -v n="$((end - start))" 'BEGIN { printf "%.2f", n/1000000 }')"
	SAMPLE_RSS="$peak"
}

median() {
	printf '%s\n' "$@" | sort -n | sed -n '3p'
}

benchmark() {
	local label="$1" fixture="$2" kind i trial elapsed rss med_ms med_rss direct_ms llvm_ms improve kind_dir
	local -a times rsses direct_times llvm_times
	if [[ "${MEH_SKIP_BENCHMARKS:-0}" == 1 || "${MEH_RUN_BENCHMARKS:-0}" != 1 ]]; then
		printf 'benchmark %s skipped (set MEH_RUN_BENCHMARKS=1 to opt in)\n' "$label"
		return 0
	fi
	for kind in direct LLVM; do
		times=(); rsses=()
		for ((i=1; i<=SAMPLES; i++)); do
			kind_dir="$(printf '%s' "$kind" | tr '[:upper:]' '[:lower:]')"
			trial="$TMP/$label-$kind_dir-$i"
			sample "$kind" "$fixture" "$trial"
			elapsed="$SAMPLE_MS"; rss="$SAMPLE_RSS"
			times+=("$elapsed"); rsses+=("$rss")
			printf '%s %s sample %d: %.2f ms / %.2f MiB\n' "$label" "$kind" "$i" \
				"$elapsed" "$(awk -v n="$rss" 'BEGIN { printf "%.2f", n/1048576 }')"
		done
		med_ms="$(median "${times[@]}")"; med_rss="$(median "${rsses[@]}")"
	printf '%s %s median: %.2f ms / %.2f MiB\n' "$label" "$kind" "$med_ms" \
			"$(awk -v n="$med_rss" 'BEGIN { printf "%.2f", n/1048576 }')"
		if [[ "$kind" == direct ]]; then direct_times=("${times[@]}"); else llvm_times=("${times[@]}"); fi
	done
	direct_ms="$(median "${direct_times[@]}")"; llvm_ms="$(median "${llvm_times[@]}")"
	improve="$(awk -v d="$direct_ms" -v l="$llvm_ms" 'BEGIN { if (l) printf "%.2f", (l-d)*100/l; else print "0.00" }')"
	awk -v p="$improve" -v label="$label" 'BEGIN { printf "%s median time improvement: %.2f%% (3%% gate: %s)\n", label, p, (p >= 3 ? "pass" : "not met") }'
}

for definitions in "$DIR"/runner/checks/*.sh; do
	# All check functions share the driver environment and helpers above.
	source "$definitions"
done


# A checkpoint records completed top-level checks. Nested helper calls are not
# recorded: they may produce temporary files consumed later in the same check.
# Pass only check functions that take no arguments.
checkpoint_fingerprint() {
	local compiler_hash source_hash
	compiler_hash="$(shasum -a 256 "$MEHC" | awk '{print $1}')"
	source_hash="$(bench_source_identity | shasum -a 256 | awk '{print $1}')"

	printf '%s\n' "$compiler_hash" "$source_hash" "$(uname -s):$(uname -m)" \
		"${MEH_BACKEND:-}" "${MEH_TEST_STDLIB:-$MEH_COMPILER_ROOT/stdlib}" "${MEH_LLVM_PREFIX:-}" \
		"${MEH_SKIP_BENCHMARKS:-0}" "${MEH_RUN_BENCHMARKS:-0}" | shasum -a 256 | awk '{print $1}'
}

checkpoint_record() {
	local key="$1" tmp="${MEH_CHECKPOINT_FILE}.tmp.$$"
	{ cat "$MEH_CHECKPOINT_FILE"; printf '%s\n' "$key"; } > "$tmp"
	mv "$tmp" "$MEH_CHECKPOINT_FILE"
	CHECKPOINT_DONE+=("$key")
}

checkpoint_contains() {
	local wanted="$1" item
	for item in "${CHECKPOINT_DONE[@]}"; do [[ "$item" == "$wanted" ]] && return 0; done
	return 1
}

checkpoint_dispatch() {
	local name="$1" caller="${FUNCNAME[2]:-}" line="${BASH_LINENO[1]:-0}"
	local key rc
	shift
	# Nested checks are part of their caller's work and must rerun with it.
	if [[ "$caller" != main && "$caller" != source ]]; then "__checkpoint_original_$name" "$@"; return; fi
	key="$(printf '%s\0' "$name" "$line" "${MEH_BACKEND:-}" "$@" | shasum -a 256 | awk '{print $1}')"
	if checkpoint_contains "$key" || checkpoint_contains "skip:$name"; then
		printf 'checkpoint: skipped %s at line %s\n' "$name" "$line"
		return 0
	fi
	"__checkpoint_original_$name" "$@"
	rc=$?
	if (( rc != 0 )); then return "$rc"; fi
	checkpoint_record "$key"
	printf 'checkpoint: completed %s at line %s\n' "$name" "$line"
}

install_checkpoints() {
	local name
	CHECKPOINT_DONE=('')
	if [[ -z "${MEH_CHECKPOINT_FILE:-}" ]]; then return; fi
	mkdir -p "$(dirname "$MEH_CHECKPOINT_FILE")"
	local fingerprint existing
	fingerprint="$(checkpoint_fingerprint)"
	existing="$(head -n 1 "$MEH_CHECKPOINT_FILE" 2>/dev/null || true)"
	if [[ "$existing" != "fingerprint:$fingerprint" ]]; then
		printf 'fingerprint:%s\n' "$fingerprint" > "$MEH_CHECKPOINT_FILE"
		if [[ "$CHECK_LIST_MODE" != 1 ]]; then
			printf 'checkpoint: reset because compiler, sources or run configuration changed\n'
		fi
	fi
	while IFS= read -r name; do
		if [[ "$name" =~ ^[0-9a-f]{64}$ || "$name" =~ ^skip:check_[[:alnum:]_]+$ ]]; then
			CHECKPOINT_DONE+=("$name")
		fi
	done < <(tail -n +2 "$MEH_CHECKPOINT_FILE")
	while IFS= read -r name; do
		[[ "$name" == check_* ]] || continue
		eval "$(declare -f "$name" | sed "1s/^$name/__checkpoint_original_$name/")"
		eval "$name() { checkpoint_dispatch '$name' \"\$@\"; }"
	done < <(declare -F | awk '{print $3}')
}

if [[ "${1:-}" == --list ]]; then
	awk '$1 ~ /^check_[[:alnum:]_]+$/ && NF == 1 { print $1 }' "$DIR"/runner/domains/*.sh
	exit 0
fi

if [[ "${1:-}" == --list-domains ]]; then
	for domain_file in "$DIR"/runner/domains/*.sh; do
		domain_name="$(basename "$domain_file" .sh)"
		printf '%s\n' "${domain_name#*_}"
	done
	exit 0
fi

CHECK_LIST_MODE=0

if [[ "${1:-}" == --domain ]]; then
	if (( $# != 2 )) || [[ ! "$2" =~ ^[a-z]+$ ]]; then
		printf 'error: expected --domain followed by a name from --list-domains\n' >&2
		exit 1
	fi
	domain="$2"
	domain_file=''
	for candidate in "$DIR"/runner/domains/*_"$domain".sh; do
		[[ -f "$candidate" ]] && domain_file="$candidate"
	done
	if [[ -z "$domain_file" ]]; then
		printf 'error: unknown domain: %s\n' "$domain" >&2
		exit 1
	fi
	if [[ -n "${MEH_CHECKPOINT_FILE:-}" ]]; then
		MEH_CHECKPOINT_FILE="${MEH_CHECKPOINT_FILE}.${domain}"
	fi
	install_checkpoints
	source "$domain_file"
	exit 0
fi

install_checkpoints

if (( $# > 0 )); then
	for check in "$@"; do
		if [[ "$check" != check_* ]] || ! declare -F "$check" > /dev/null; then
			printf 'error: unknown check: %s\n' "$check" >&2
			exit 1
		fi
	done
	for check in "$@"; do "$check"; done
	exit 0
fi

for domain_file in "$DIR"/runner/domains/*.sh; do
	source "$domain_file"
done
