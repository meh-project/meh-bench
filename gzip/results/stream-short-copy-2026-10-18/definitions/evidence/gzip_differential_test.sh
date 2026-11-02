#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
MEH=${MEH:-${1:-$ROOT/mehc/mehc}}
[ "$#" -le 1 ] || { echo "usage: $0 [path/to/mehc]" >&2; exit 2; }
[ -x "$MEH" ] || { echo "error: mehc not found at $MEH" >&2; exit 1; }

WORK=$(mktemp -d /tmp/meh-gzip-differential.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
"$ROOT/tests/meh-test/build.sh" "$MEH" "$WORK/meh-test"
"$WORK/meh-test" gzip-fixtures "$WORK"

MEH_GZIP_PLAIN="$WORK/plain" \
MEH_GZIP_ZLIB="$WORK/zlib" \
MEH_GZIP_GZIP="$WORK/gzip" \
MEH_GZIP_OUT="$WORK/out" \
MEH_GZIP_RAW_BAD="$WORK/raw-bad" \
MEH_GZIP_ZLIB_BAD="$WORK/zlib-bad" \
MEH_GZIP_GZIP_BAD="$WORK/gzip-bad" \
"$MEH" build "$ROOT/tests/gzip/differential.meh" -o "$WORK/test" --force >/dev/null

MEH_GZIP_PLAIN="$WORK/plain" \
MEH_GZIP_ZLIB="$WORK/zlib" \
MEH_GZIP_GZIP="$WORK/gzip" \
MEH_GZIP_OUT="$WORK/out" \
MEH_GZIP_RAW_BAD="$WORK/raw-bad" \
MEH_GZIP_ZLIB_BAD="$WORK/zlib-bad" \
MEH_GZIP_GZIP_BAD="$WORK/gzip-bad" \
"$WORK/test" >/dev/null

"$WORK/meh-test" gzip-verify "$WORK"

"$MEH" build "$ROOT/tests/gzip/codec_regressions.meh" -o "$WORK/codec-regressions" --force >/dev/null
"$WORK/codec-regressions"
"$WORK/codec-regressions" bounds

"$MEH" build "$ROOT/tests/gzip/huffman_secondary.meh" -o "$WORK/huffman-secondary" --force >/dev/null
"$WORK/huffman-secondary" "$WORK/huffman-secondary.gz" "$WORK/huffman-secondary.expected"
gzip -t "$WORK/huffman-secondary.gz"
gzip -cd "$WORK/huffman-secondary.gz" > "$WORK/huffman-secondary.decoded"
cmp "$WORK/huffman-secondary.decoded" "$WORK/huffman-secondary.expected"

for file in "$WORK"/out/*.gz; do
	gzip -cd "$file" > "$WORK/decoded"
	name=${file##*/}
	name=${name%.gz}
	cmp "$WORK/decoded" "$WORK/plain/$name"
done

bash "$ROOT/tests/gzip/quick_match_test.sh" "$MEH"
bash "$ROOT/tests/gzip/match_length_test.sh" "$MEH"
bash "$ROOT/tests/gzip/match_insert_test.sh" "$MEH"
bash "$ROOT/tests/gzip/inflate_copy_test.sh" "$MEH"
bash "$ROOT/tests/gzip/stream_short_copy_test.sh" "$MEH"

echo "gzip differential tests ok"
