# Reuse validated DEFLATE table item pointers

This phase changes memory decoding in `stdlib/deflate/inflate.meh`, relative
to `07216043`. The compiler, runtime, encoder and streaming decoder are
unchanged. Builds use the verified compiler from `1b7290e9`, SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`,
the native NEON pipeline, `-O2` and full static runtime/stdlib.

## Implementation and safety

The memory code loop formerly retained, bounds-checked and released each
RFC length/distance array for each item lookup. It now caches the four item
pointers once per call and reads the same int64 entries directly. The array
arguments retain ownership for the complete call, and no call mutates these
private arrays. Both callers supply the same 29-entry length and 30-entry
distance tables as before.

All symbol validation remains before the item reads. Negative symbols return
errors; literals and the end marker leave the match path; symbols above 285
and distance symbols above 29 return errors. Thus length indices are 0–28
and distance indices 0–29. Output limits, distance-to-history validation,
capacity growth and extra-bit truncation checks remain unchanged. The change
does not widen any read or alter table contents, decoded bytes or heap buffers.

Ordinary native disassembly contains zero `listBounds` call sites in this
loop, down from six (four common and two checked-reader fallbacks). Its
frame grows from 624 to 736 bytes to retain the additional locals. The
instruction section shrinks by 256 bytes in the memory, coroutine and
compression executables. The latter statically retains decoder code, so
ordinary compression is timed separately despite unchanged encoder source.
The final root-path and private pilot builds have identical instruction
sections, as do stripped and symbol-bearing memory builds.

## Verification and measurement

The permanent codec regression adds independently specified fixed blocks
containing reserved length symbols 286/287 and distance symbols 30/31. It
requires the intended decoder errors, exercising validation before unchecked
item reads. Existing differential cases cover valid raw DEFLATE, zlib and
gzip, output limits, malformed/truncated input, secondary Huffman tables,
history bounds, guarded copies and streamed/tar decoding.

Timing rotates baseline, candidate and an identical-file baseline control,
with two warmups per input. The unchanged memory fixture preloads input,
times the complete `gzip.Gunzip` operation, then writes output. Every execution
verifies the decoded SHA-256. The separate joined-task fixture warms one worker
and includes task spawn/join around decoding with `MEHPROCS=1`. Compression
checks exact encoded identity and system-gzip warmup decoding. Source, binary
and input hashes are guarded. No builds, profiles or bootstrap reporting
overlap timing. Paired intervals use 10,000 median resamples, seed 20261018.

Hardware: Apple M1 Max, macOS 26.7.1. This phase's gzip references retain the
previous phase's content and filename headers, recorded in `inputs.tsv`.

## Retained results

Final root-path builds have 75 runs per variant on all 22 inputs. Elapsed-time
savings below compare medians, rather than reporting throughput gains.

| Input | Memory baseline → candidate | Time saved | Joined-task time saved |
| --- | ---: | ---: | ---: |
| Mixed | 4.413 → 4.116 ms | 6.7% | 8.5% |
| Repeated text | 4.663 → 4.240 ms | 9.1% | 13.4% |
| Compiler source | 11.039 → 9.738 ms | 11.8% | 10.6% |
| Alice | 2.140 → 1.905 ms | 11.0% | 11.4% |
| Kennedy | 9.278 → 7.820 ms | 15.7% | 13.4% |
| Period 1 | 4.255 → 3.873 ms | 9.0% | 12.9% |
| Period 3 | 5.431 → 4.894 ms | 9.9% | 12.0% |
| Period 5 | 5.548 → 4.960 ms | 10.6% | 9.1% |
| Period 7 | 5.806 → 5.281 ms | 9.0% | 8.3% |

Mixed's memory paired interval is −7.40% to −6.47%; all 75 candidate pairs
are faster. Its joined-task interval is −8.97% to −7.60%, again 75/75 faster.
All other ordinary corpora improve by roughly 2–13%, except ambiguous grammar
and random observations. They receive 375 runs in both memory and coroutine
fixtures. Grammar then saves 1.7% of ordinary median time and 1.2% inside the
joined task, with paired intervals below zero against both baseline labels.
Random's intervals include zero in both fixtures; no gain or repeatable loss
is established for stored-only random data.

Peak RSS medians rise by one 16 KiB page on every input in memory and
coroutine cohorts. The implementation adds no heap buffer; the measured native
frame grows by 112 bytes. The process RSS difference is retained as observed,
without attributing the whole page to that frame. This phase retains the
speed improvement with that measured memory cost. Linked memory executable
size is unchanged; coroutine and compression files shrink 16 and 32 bytes.

Ordinary compression has 75 runs on every input, with identical compressed
bytes, equal median peak RSS and no established gain. A small positive
period-five paired interval against one baseline label receives 375 runs.
Its final candidate median is 0.11% lower than baseline and 0.02% lower than
control; both intervals include zero. No repeatable compression loss is found.

Native and LLVM full gzip differential and streaming/tar suites pass,
including the reserved-code tests, all existing compression guard kernels and
all three memory-copy guard modes. Initial test-only comment syntax and error
prefix corrections are documented in the archive; all final runs pass.

## Evidence

Adjacent TSVs retain final paired results, identical-baseline controls, code
identities and the input manifest. `evidence.tar.gz` contains all 21,465 timed
samples, validation logs, source snapshots, runners, build logs and disassembly.
Warmups also validate output but are excluded from the timed-row count.
`SHA256SUMS` covers published files. The separate
[stream-interface investigation](../stream-interfaces-2026-10-18/README.md)
measures file and output-loop costs without changing the streaming source.
