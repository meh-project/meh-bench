#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Benchmarks gzip()/gunzip() (the DEFLATE codec in the gzip stdlib module)
# against zlib (C++) and compress/gzip (Go). Each implementation compresses a
# generated sample file and measures two explicitly different decompression
# workloads. Every result is verified first: the
# compressed output must decode with the system gzip back to the sample, and
# the decompressed output must equal the sample, byte for byte. Each workload
# reports its own operation time as ns below 1ms or ms otherwise.
#
# Usage:
#   ./run.sh                  # defaults: 11 measured rounds, 8MB sample
#   REPEATS=5 ./run.sh        # more repeats for stable timing
#   SAMPLE_BYTES=200000 ./run.sh
#   OPT=Os ./run.sh           # Meh optimisation level (O0..O3, Os)
#   MEH=/path/to/meh ./run.sh
#   ./run.sh --smoke          # one repeat, small sample (used by ctest)
set -uo pipefail

format_duration_ns() {
	awk -v ns="$1" 'BEGIN { if (ns < 1000000) printf "%dns", ns; else printf "%.3fms", ns / 1000000 }'
}

median() {
	printf '%s\n' "$@" | sort -n | awk '{ value[NR]=$1 } END { print value[(NR+1)/2] }'
}

DIR="$(cd "$(dirname "$0")" && pwd)"
MEHC="${MEHC:-mehc}"
REPEATS="${REPEATS:-11}"
WARMUPS="${WARMUPS:-2}"
SAMPLE_BYTES="${SAMPLE_BYTES:-8000000}"
OPT="${OPT:-balanced}"
MEMORY="${MEMORY:-}"
GO_BIN="${GO_BIN:-go}"
cd "$ROOT"
. "$MEH_BENCH_ROOT/compiler.sh"
bench_resolve_compiler MEHC
bench_report_compiler "meh" "$MEHC"

if [ "${1:-}" = "--smoke" ]; then
	REPEATS=1
	SAMPLE_BYTES=200000
	SMOKE=1
fi

if ! command -v "$GO_BIN" >/dev/null 2>&1; then
	if [ "${SMOKE:-}" = "1" ]; then
		echo "go not found; skipping gzip benchmark smoke test"
		exit 0
	fi
	echo "error: $GO_BIN not found" >&2
	exit 1
fi

CXX_BIN="${CXX:-c++}"
command -v "$CXX_BIN" >/dev/null 2>&1 || { echo "error: C++ compiler not found on PATH (set CXX to an executable)" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export GOCACHE="$TMP/go-cache"
export GOPATH="$TMP/go-path"


meh_build_args=("--opt=$OPT")
if [ -n "$MEMORY" ]; then
	meh_build_args+=(--memory "$MEMORY")
fi
echo "== building meh workloads =="
for name in compress decompress gunzip_stream; do
	"$MEHC" build "$DIR/meh/$name.meh" "${meh_build_args[@]}" -o "$TMP/${name}_meh" --force \
		|| { echo "build failed: meh/$name.meh"; exit 1; }
done

echo "== building c++ workloads =="
for name in compress decompress gunzip_stream; do
	"$CXX_BIN" -O2 -std=c++26 "$DIR/cpp/$name.cpp" -lz -o "$TMP/${name}_cpp" \
		|| { echo "build failed: cpp/$name.cpp"; exit 1; }
done

echo "== building go workloads =="
( cd "$DIR/go" && "$GO_BIN" build -o "$TMP/generate_go" "./generate" ) \
	|| { echo "build failed: go/generate"; exit 1; }
for name in compress decompress gunzip_stream; do
	( cd "$DIR/go" && "$GO_BIN" build -o "$TMP/${name}_go" "./$name" ) \
		|| { echo "build failed: go/$name"; exit 1; }
done

echo "== generating ${SAMPLE_BYTES}-byte sample =="
# A realistic mix: text, random bytes and text again — exercising LZ77 +
# Huffman on the repetitive runs and the stored-block path on the random run,
# and leaving a reference stream of meaningful size for the decompress side.
SAMPLE="$TMP/sample.bin"
TEXT="$TMP/text.txt"
yes 'The quick brown fox jumps over the lazy dog. Pack my box with five dozen
liquor jugs. How vexingly quick daft zebras jump! 0123456789 abcdefghijklm
nopqrstuvwxyz ABCDEFGHIJKLMNOPQRSTUVWXYZ.' | head -c $((SAMPLE_BYTES / 3)) > "$TEXT"
cat "$TEXT" > "$SAMPLE"
"$TMP/generate_go" $((SAMPLE_BYTES / 3)) "$TMP/random.bin"
cat "$TMP/random.bin" >> "$SAMPLE"
cat "$TEXT" >> "$SAMPLE"
# A reference stream for the decompress side, from the system gzip at -9.
gzip -9 -c "$SAMPLE" > "$TMP/reference.gz"

echo "== verifying =="
languages=(meh cpp go)
# Verification results indexed by name*3+lang: 0-2 compress, 3-5 inflate-memory.
declare -a v_ok v_size s_ok
lang_index() { # langname -> 0..2
	case "$1" in
		meh) echo 0 ;;
		cpp) echo 1 ;;
		go) echo 2 ;;
	esac
}
stream_expected="$(wc -c < "$SAMPLE" | awk '{print $1}')"
for lang in "${languages[@]}"; do
	li="$(lang_index "$lang")"
	bin="$TMP/compress_$lang"
	if ! "$bin" "$SAMPLE" "$TMP/sample.$lang.gz" > "$TMP/csize.$lang" 2>/dev/null; then
		echo "  compress_$lang: FAILED"; v_ok[$li]=0; v_size[$li]=""; continue
	fi
	if ! gzip -cd "$TMP/sample.$lang.gz" | cmp -s - "$SAMPLE"; then
		echo "  compress_$lang: output does not decode to the sample"
		v_ok[$li]=0; v_size[$li]=""; continue
	fi
	v_ok[$li]=1
	v_size[$li]="$(cat "$TMP/csize.$lang")"
done
for lang in "${languages[@]}"; do
	li="$(lang_index "$lang")"
	bin="$TMP/decompress_$lang"
	if ! "$bin" "$TMP/reference.gz" "$TMP/out.$lang" > /dev/null 2>&1; then
		echo "  decompress_$lang: FAILED"; v_ok[$((3 + li))]=0; continue
	fi
	if ! cmp -s "$TMP/out.$lang" "$SAMPLE"; then
		echo "  decompress_$lang: output differs from the sample"; v_ok[$((3 + li))]=0
	else
		v_ok[$((3 + li))]=1
	fi
done
for lang in "${languages[@]}"; do
	li="$(lang_index "$lang")"
	if ! "$TMP/gunzip_stream_$lang" "$TMP/reference.gz" > "$TMP/stream_size.$lang" 2>/dev/null; then
		echo "  gunzip-stream_$lang: FAILED"; s_ok[$li]=0; continue
	fi
	if [ "$(cat "$TMP/stream_size.$lang")" != "$stream_expected" ]; then
		echo "  gunzip-stream_$lang: copied byte count differs from the sample"; s_ok[$li]=0
	else
		s_ok[$li]=1
	fi
done

# Every encoder's output must decode with every decoder, so the three
# implementations are verified interoperable in both directions.
echo "== cross-verifying (encoder -> decoder) =="
for enc in "${languages[@]}"; do
	for dec in "${languages[@]}"; do
		if ! "$TMP/decompress_$dec" "$TMP/sample.$enc.gz" "$TMP/cross.$enc.$dec" > /dev/null 2>&1; then
			echo "  FAIL: $enc -> $dec (decode error)"
			exit 1
		fi
		if ! cmp -s "$TMP/cross.$enc.$dec" "$SAMPLE"; then
			echo "  FAIL: $enc -> $dec (output differs from the sample)"
			exit 1
		fi
	done
done

declare -a s_real s_rss
for lang in "${languages[@]}"; do
	li="$(lang_index "$lang")"
	times=()
	peak=0
	ok="${s_ok[$li]}"
	if [ "$ok" = "1" ]; then
		for r in $(seq 1 "$WARMUPS"); do "$TMP/gunzip_stream_$lang" "$TMP/reference.gz" >/dev/null 2>/dev/null || exit 1; done
		for r in $(seq 1 "$REPEATS"); do
			timing="$TMP/timing.gunzip-stream.$lang"
			"$TMP/gunzip_stream_$lang" "$TMP/reference.gz" > /dev/null 2>"$timing"
			status=$?
			if [ "$status" -ne 0 ]; then
				echo "  gunzip-stream_$lang: FAILED (exit $status)"; ok=0; break
			fi
			ns="$(awk '$1 == "bench_time_ns" {print $2; exit}' "$timing")"
			rss="$(awk '$1 == "bench_peak_rss_bytes" {print $2; exit}' "$timing")"
			if [ -z "$ns" ] || [ -z "$rss" ]; then
				echo "  gunzip-stream_$lang: missing timing data"; ok=0; break
			fi
			times+=("$ns")
			peak="$(awk -v a="$peak" -v b="$rss" 'BEGIN{print (a>b?a:b)}')"
		done
	fi
	best=0
	if [ "${#times[@]}" -gt 0 ]; then best="$(median "${times[@]}")"; fi
	s_real[$li]="$best"; s_rss[$li]="$peak"; s_ok[$li]="$ok"
done
echo "  all nine encoder->decoder combinations decode to the sample"

echo "== running (${REPEATS} repeats) =="
declare -a b_real b_rss b_ok
idx=0
for name in compress decompress; do
	for lang in "${languages[@]}"; do
		li="$(lang_index "$lang")"
		base="$((li))"
		[ "$name" = "decompress" ] && base="$((3 + li))"
		bin="$TMP/${name}_${lang}"
		times=()
		peak=0
		ok="${v_ok[$base]}"
		if [ "$ok" = "1" ]; then
			in="$SAMPLE"
			outarg="$TMP/timed.gz"
			if [ "$name" = "decompress" ]; then
				in="$TMP/reference.gz"
				outarg="$TMP/timed.out"
			fi
			for r in $(seq 1 "$WARMUPS"); do "$bin" "$in" "$outarg" >/dev/null 2>/dev/null || exit 1; done
			for r in $(seq 1 "$REPEATS"); do
				timing="$TMP/timing.$name.$lang"
				"$bin" "$in" "$outarg" >/dev/null 2>"$timing"
				status=$?
				if [ "$status" -ne 0 ]; then
					echo "  ${name}_${lang}: FAILED (exit $status)"
					ok=0
					break
				fi
				ns="$(awk '$1 == "bench_time_ns" {print $2; exit}' "$timing")"
				if [ -z "$ns" ]; then
					echo "${name}_${lang}: missing bench_time_ns" >&2
					ok=0
					break
				fi
				rss="$(awk '$1 == "bench_peak_rss_bytes" {print $2; exit}' "$timing")"
				if [ -z "$rss" ]; then
					echo "${name}_${lang}: missing bench_peak_rss_bytes" >&2
					ok=0
					break
				fi
				times+=("$ns")
				peak="$(awk -v a="$peak" -v b="$rss" 'BEGIN{print (a>b?a:b)}')"
			done
		fi
		best=0
		if [ "${#times[@]}" -gt 0 ]; then best="$(median "${times[@]}")"; fi
		b_real[$idx]="$best"; b_rss[$idx]="$peak"; b_ok[$idx]="$ok"; idx=$((idx+1))
	done
done

raw="$(wc -c < "$SAMPLE")"
comp="$(wc -c < "$TMP/reference.gz")"

echo
echo "sample: $raw bytes, gzip -9 reference: $comp bytes"
printf "%-22s %12s %12s\n" "bench" "median" "peak (KiB)"
echo "----------------------------------------------------------"
idx=0
for name in compress decompress; do
	for lang in "${languages[@]}"; do
		real="${b_real[$idx]}"; rss="${b_rss[$idx]}"; ok="${b_ok[$idx]}"; idx=$((idx+1))
		label="$name ($lang)"
		[ "$name" = "decompress" ] && label="inflate-memory ($lang)"
		if [ "$ok" != "1" ]; then
			printf "%-22s %12s %12s\n" "$label" "FAIL" "FAIL"
			continue
		fi
		kib="$(awk -v a="$rss" 'BEGIN{printf "%.2f", a/1024}')"
		printf "%-22s %12s %12s\n" "$label" "$(format_duration_ns "$real")" "$kib"
	done
done
for lang in "${languages[@]}"; do
	li="$(lang_index "$lang")"
	real="${s_real[$li]}"; rss="${s_rss[$li]}"; ok="${s_ok[$li]}"
	label="gunzip-stream ($lang)"
	if [ "$ok" != "1" ]; then
		printf "%-22s %12s %12s\n" "$label" "FAIL" "FAIL"
		continue
	fi
	kib="$(awk -v a="$rss" 'BEGIN{printf "%.2f", a/1024}')"
	printf "%-22s %12s %12s\n" "$label" "$(format_duration_ns "$real")" "$kib"
done
echo
for lang in "${languages[@]}"; do
	echo "  compressed size ($lang): $(cat "$TMP/csize.$lang" 2>/dev/null)"
done
echo
echo "mehc: $($MEHC version 2>/dev/null | head -1) (-$OPT, memory=${MEMORY:-default})"
echo "c++:  $($CXX_BIN --version 2>/dev/null | head -1)"
echo "go:   $("$GO_BIN" version 2>/dev/null)"
host="$(sysctl -n machdep.cpu.brand_string 2>/dev/null || true)"
echo "host: ${host:-unknown}"
