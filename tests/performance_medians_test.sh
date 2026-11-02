#!/usr/bin/env bash
set -euo pipefail
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MEH_COMPILER_ROOT=${MEH_COMPILER_ROOT:-$root/../meh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/meh-performance-medians.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
header='fixture\tbackend\tsample\tbatch_count\tstatus\twall_s_per_run\tuser_s_per_run\tsystem_s_per_run\tmaxrss_bytes'
printf "$header\n" > "$tmp/valid.tsv"
for backend in llvm darwin-arm64 baseline-direct; do
	for sample in 1 2 3; do
		printf 'numeric_arrays\t%s\t%d\t5\t0\t%d.0\t1.0\t0.0\t%d\n' \
			"$backend" "$sample" "$sample" "$((sample * 100))" >> "$tmp/valid.tsv"
	done
done
aggregate() {
	awk -v samples=3 -v batches=5 -v fixtures=numeric_arrays \
		-v backends='llvm darwin-arm64 baseline-direct' \
		-f "$root/darwin-arm64/performance/medians.awk" "$1"
}
aggregate "$tmp/valid.tsv" > "$tmp/actual"
for backend in llvm darwin-arm64 baseline-direct; do
	printf 'numeric_arrays\t%s\t3\t5\t2.000000\t1.000000\t0.000000\t200\n' "$backend"
done > "$tmp/expected"
cmp "$tmp/expected" "$tmp/actual"
for invalid in duplicate missing unknown failed malformed; do
	cp "$tmp/valid.tsv" "$tmp/$invalid.tsv"
	case $invalid in
		duplicate) tail -1 "$tmp/valid.tsv" >> "$tmp/$invalid.tsv" ;;
		missing) sed '$d' "$tmp/valid.tsv" > "$tmp/$invalid.tsv" ;;
		unknown) sed 's/baseline-direct/unrecognised/' "$tmp/valid.tsv" > "$tmp/$invalid.tsv" ;;
		failed) sed 's/\t0\t/\t1\t/' "$tmp/valid.tsv" > "$tmp/$invalid.tsv" ;;
		malformed) printf 'bad row\n' >> "$tmp/$invalid.tsv" ;;
	esac
	if aggregate "$tmp/$invalid.tsv" > "$tmp/$invalid.stdout" 2> "$tmp/$invalid.stderr"; then
		printf 'error: accepted %s measurements\n' "$invalid" >&2
		exit 1
	fi
	[[ -s $tmp/$invalid.stderr ]]
done
printf 'performance_medians_test: three-way medians and invalid sample rejection pass\n'
