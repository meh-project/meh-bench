# Compression corpora

Fetch the pinned archives and extract 23 inputs (~49.6 MB):

```sh
gzip/corpus/fetch.sh
```

The default cache is `/tmp/meh-compression-corpora`; pass a directory or set
`MEH_CORPUS_DIR` to retain it elsewhere. The script checks archive SHA-256s
before extraction, then checks every output against `inputs.sha256`. Changed
upstream archives fail verification; inspect and deliberately update the pins
rather than silently accepting a new benchmark. Downloads and extracted texts
stay outside Git. Requirements: curl, shasum, tar, unzip, iconv and Go.

## Inputs and provenance

| Collection | Files | Uncompressed bytes | Source |
|---|---:|---:|---|
| Canterbury | 11 | 2,810,784 | [Official descriptions and download](https://corpus.canterbury.ac.nz/descriptions/) |
| Aozora: 萩原朔太郎, 月に吠える | 1 | 101,760 | [Card 859](https://www.aozora.gr.jp/cards/000067/card859.html) |
| Aozora: 宮沢賢治, 『春と修羅』 | 1 | 164,025 | [Card 1058](https://www.aozora.gr.jp/cards/000081/card1058.html) |
| ORACC: SAA01, The Correspondence of Sargon II, Part I | 1 (264 texts) | 196,777 | [Project](http://oracc.museum.upenn.edu/saao/saa01/), [JSON archive](http://oracc.museum.upenn.edu/json/saao-saa01.zip) |
| Canterbury Large (`bible.txt`, `E.coli`, `world192.txt`) | 3 | 11,159,297 | [Official descriptions and download](https://corpus.canterbury.ac.nz/descriptions/) |
| Silesia subset (`dickens`, `ooffice`, `xml`) | 3 | 21,690,992 | [Silesia Compression Corpus](https://sun.aei.polsl.pl/~sdeor/index.php?page=silesia) |
| Synthetic (`json-api.json`, `incompressible.bin`, `mixed-entropy.bin`) | 3 | 12,582,810 | Deterministic generator in `gzip/corpus/synthetic/main.go` |

Canterbury's original eleven files are extracted byte for byte, including the
spreadsheet, fax bitmap and SPARC executable. Nothing is executed. The Calgary,
Large and Artificial collections are not included in this initial set.

The Aozora ZIPs contain `02tsukini_hoeru.txt` and `haruto_shura.txt` in Shift-JIS.
Convert those complete files with `iconv -f SHIFT_JIS -t UTF-8`, preserving line
endings, ruby notation and editorial credits. Do not benchmark the ZIP containers.
`ICONV_BIN` defaults to `/usr/bin/iconv`; another converter must produce the same
pinned bytes. Converter mappings can differ, so output verification is required.
Retain Aozora's embedded attribution and consult its
[usage guide](https://www.aozora.gr.jp/guide/kijyunn.html) before redistribution.

ORACC's downloadable JSON includes actual Unicode cuneiform in the GDL `utf8`
fields. `oracc/main.go` sorts corpus records by archive path, traverses CDL text
order, joins each word's supplied signs, separates words with one ASCII space,
lines with LF and texts with a blank line. Nested `group` and `seq` arrays are
traversed only when no compound `utf8` spelling is supplied. An explicit GDL
ellipsis becomes `…`. Other missing spellings or unexpected word languages fail
extraction. The source contains Akkadian (`akk-x-neoass`) words with Sumerian
logograms, damaged/reconstructed signs, `x` and private-use spellings; these are
preserved as supplied. Editorial JSON, transliteration, IDs and translations are
excluded. This is a deterministic benchmark rendering, not a diplomatic edition.
The archive records a June 2024 snapshot and declares CC0 in its metadata.
The official download endpoint currently works over HTTP; its content hash is
pinned. No TLS verification is disabled.

These sources retain their own terms; repository licensing does not relicense
external corpus data. Pins were established on 18 October 2026.

## Measurement

Build the existing gzip comparison fixtures once, then measure all files:

```sh
MEHC=/path/to/current/mehc gzip/corpus/build.sh /tmp/meh-corpus-bins
/tmp/meh-corpus-bins/corpus-compare \
  -bins /tmp/meh-corpus-bins -output /tmp/meh-corpus-results
```

Run from the repository root, or pass `-manifest /path/to/inputs.sha256`.
Use `-inputs` for another cache. The output directory must be new. Results retain
input/executable hashes, per-file compressed sizes, every timing sample, median,
p95 (nearest rank) and peak RSS. The default seven samples rotate variant order;
use `-repeats 15` to confirm a regression. Builds, reference compression and
verification are outside the timed samples. Timing boundaries are those of the
existing fixtures: codec time for compression/memory inflation, source reads plus
decoding for streaming inflation. RSS covers the process, not just codec buffers.
Summaries display RSS in KiB (1,024 bytes), plus the absolute KiB difference
from the first variant. Raw byte counts remain in both samples and summaries.

The runner checks input hashes, verifies each encoder with Go's independent gzip
decoder, then cross-checks every decoder against every encoder and the Go level-9
reference. Memory outputs must match byte for byte; discard-stream outputs must
report the exact byte count. Functional streaming byte checks remain in the gzip
suite. Any mismatch stops the run; a partial result is not an acceptance result.
For paired compiler/codec comparisons, provide prebuilt executables named
`compress_SUFFIX`, `decompress_SUFFIX`, `gunzip_stream_SUFFIX` and use, for example,
`-variants base,candidate`. Keep sources, flags, runtime and inputs matched.

Report per-file results and distinguish collections; these small files are useful
for setup costs as well as throughput. UTF-8 character width does not determine
DEFLATE Huffman code length: DEFLATE codes bytes and match tokens. Measure the
actual encoded code distribution before calling either multilingual input a
long-code stress test. Explicit 10–15 bit fixtures in `tests/gzip` cover legality
independently of natural-language frequency distributions.

Extractor checks (no network):

```sh
GO111MODULE=off go test ./gzip/corpus/oracc
```

The [18 October 2026 Darwin/arm64 measurements](../efficiency.md#adaptive-long-code-tables-and-multilingual-corpus-results)
include the [per-file time and memory summary](results/darwin-arm64-2026-10-18.tsv)
and [compressed sizes](results/darwin-arm64-2026-10-18-sizes.tsv).
`base` is the preceding Huffman decoder with the backwards-match fix;
`meh` adds adaptive long-code tables; `carrier` additionally uses the separate
register-allocation experiment; `llvm` uses the same current codec sources with
the LLVM backend; `cpp` is zlib level 6 and `go` is Go's default compressor.
These compressor policies differ, so compressed sizes are reported alongside
speed. All decoders receive the same Go level-9 reference stream.
