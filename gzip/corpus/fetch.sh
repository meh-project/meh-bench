#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Fetch pinned source archives; keep copyrighted corpus data outside Git.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
DEST="${1:-${MEH_CORPUS_DIR:-/tmp/meh-compression-corpora}}"
mkdir -p "$DEST/downloads" "$DEST/inputs/canterbury" "$DEST/inputs/canterbury-large" "$DEST/inputs/aozora" "$DEST/inputs/oracc" "$DEST/inputs/silesia" "$DEST/inputs/synthetic"
DEST="$(cd "$DEST" && pwd)"
export GOCACHE="${GOCACHE:-$DEST/go-cache}"
GO_BIN="${GO_BIN:-go}"
ICONV_BIN="${ICONV_BIN:-/usr/bin/iconv}"

hash() { shasum -a 256 "$1" | awk '{print $1}'; }
while IFS=$'\t' read -r expected name url; do
	[[ $expected == \#* || -z $expected ]] && continue
	archive="$DEST/downloads/$name"
	if [[ ! -f $archive ]]; then
		curl -fLsS --connect-timeout 15 --max-time 180 "$url" -o "$archive.part"
		[[ $(hash "$archive.part") == "$expected" ]] || { echo "hash mismatch: $url" >&2; exit 1; }
		mv "$archive.part" "$archive"
	fi
	[[ $(hash "$archive") == "$expected" ]] || { echo "hash mismatch: $archive" >&2; exit 1; }
done < "$DIR/archives.tsv"

# Extract named regular files only; never unpack arbitrary archive paths.
for name in alice29.txt asyoulik.txt cp.html fields.c grammar.lsp kennedy.xls lcet10.txt plrabn12.txt ptt5 sum xargs.1; do
	tar -xOf "$DEST/downloads/cantrbry.tar.gz" "$name" > "$DEST/inputs/canterbury/$name"
done
for name in bible.txt E.coli world192.txt; do
	tar -xOf "$DEST/downloads/large.tar.gz" "$name" > "$DEST/inputs/canterbury-large/$name"
done
for name in dickens ooffice xml; do
	unzip -p "$DEST/downloads/silesia.zip" "$name" > "$DEST/inputs/silesia/$name"
done
"$GO_BIN" run "$DIR/synthetic/main.go" "$DEST/inputs/synthetic"
unzip -p "$DEST/downloads/aozora-859.zip" 02tsukini_hoeru.txt | "$ICONV_BIN" -f SHIFT_JIS -t UTF-8 > "$DEST/inputs/aozora/tsuki-ni-hoeru.utf8.txt"
unzip -p "$DEST/downloads/aozora-1058.zip" haruto_shura.txt | "$ICONV_BIN" -f SHIFT_JIS -t UTF-8 > "$DEST/inputs/aozora/haru-to-shura.utf8.txt"
"$GO_BIN" run "$DIR/oracc/main.go" "$DEST/downloads/oracc-saao-saa01.zip" "$DEST/inputs/oracc/saa01.utf8.txt"
( cd "$DEST/inputs" && shasum -a 256 -c "$DIR/inputs.sha256" )
echo "Verified corpus inputs: $DEST/inputs"
