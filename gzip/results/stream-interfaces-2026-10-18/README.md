# Isolate gzip stream interface costs

This investigation follows the observation that zlib streams the mixed sample
in under one millisecond. It measures the file, source-adapter and output-loop
paths separately before choosing another optimisation. It retains no change
to stream buffering, interfaces or the streaming decoder.

## Comparable streaming fixtures

The unchanged repository fixtures open their input before timing and close it
afterwards. Their intervals include source reads, decoder initialisation,
complete decoding and trailer/checksum validation, discarding the output.
Meh uses `io.Copy` with a 32 KiB buffer, Go uses `io.Copy(io.Discard, ...)`,
and C++ repeatedly calls `gzread` with a 64 KiB buffer. These are full file
decodes, with warm filesystem caches; they do not measure cold storage.

Fifteen rotating runs per implementation on all 22 existing inputs give:

| Input | Meh | Go | zlib |
| --- | ---: | ---: | ---: |
| Mixed, 7,999,998 bytes | 5.743 ms | 2.030 ms | 0.928 ms |
| Random | 3.952 ms | 2.057 ms | 1.384 ms |
| Compiler source | 13.504 ms | 4.354 ms | 1.198 ms |
| Repeated text | 6.244 ms | 1.904 ms | 0.713 ms |

The zlib streaming result is faster than its memory benchmark partly because
the latter appends all decoded bytes into a growing vector. Streaming reuses
one discard buffer. Go's memory fixture likewise retains the complete output
using `io.ReadAll`. The different output requirements matter when comparing
streaming with memory results; the streaming comparison itself shares the
discard-output requirement.

## Isolated Meh measurements

One separate executable contains every diagnostic mode, keeping its code
layout constant. Each input has two warmups and 75 rotating runs per mode,
including an identical-mode file control. Sources, executable and input hashes
are guarded. No builds or other benchmarks overlap these timings.

The preloaded variant reads the compressed file before timing, then supplies
it through the same `io.Reader` contract. A small C bridge uses `memcpy` to
fill the decoder's unchanged 32 KiB source buffer. It preserves the streaming
decoder, refill logic, interface dispatch and output path. It therefore
substitutes bounded memory copies for file reads rather than making refill
work disappear.

| Input | File stream | Preloaded stream | Copy compressed file to discard | Source calls |
| --- | ---: | ---: | ---: | ---: |
| Mixed | 5.671 ms | 5.558 ms | 0.148 ms | 84 |
| Random | 3.924 ms | 3.633 ms | 0.450 ms | 246 |
| Compiler source | 13.555 ms | 13.494 ms | 0.024 ms | 10 |
| Repeated text | 6.084 ms | 6.066 ms | 0.011 ms | 2 |

Mixed's paired preloading interval is −2.44% to −1.83%, random's −7.77% to
−6.69%, source's −0.69% to −0.21%, and text's −0.56% to +0.11%. The separate
control intervals include zero. No preloading gain is established for text.
Preloading raises mixed process RSS from 1,867,776 to 4,571,136 bytes, so this
is a diagnostic rather than a proposed replacement for file streaming.

The copy-only mode reads the compressed bytes through `os.File` and
`io.Copy` without decoding. It performs less work than decoding and does not
provide an exact subtractable component time. The counted mode wraps the
source interface; it confirms all 2,690,100 mixed compressed bytes are read in
84 calls, including EOF. Its paired mixed interval includes zero, so the
counting adapter's overhead is not resolved at this precision.

Direct concrete `GzipReader.read` calls bypass `io.Copy` and the discard-writer
interface. At 32/64/256 KiB output sizes, mixed medians are 5.680/5.701/5.735
ms, compared with 5.671 ms for ordinary `io.Copy`. No useful speed gain is
established. Source and text also show no useful direct-loop gain. Enlarging
this output buffer is not retained. Compressed-input buffer resizing is a
different experiment and has not been tested here.

## Implication and limits

File/source overhead is measurable, especially for the nearly incompressible
input, but removing file reads leaves most of the mixed and source gaps.
The evidence directs further work towards the incremental decoder and its
history-buffer architecture. The current implementation writes decoded bytes
to both the caller's output and a history ring, and periods shorter than eight
still use byte-at-a-time match emission. The earlier
[stream-copy profile](../stream-copy-2026-10-18/README.md) also identifies copy
and CRC work as substantial; its sampled shares predate that retained change
and are not asserted as current exact costs.

These results do not rule out costs from short network reads, uncached disk,
different buffer sizes or other readers. Every decode checks output length
and the gzip trailer, as the canonical discard benchmark does; this diagnostic
does not independently hash discarded bytes. The concurrent memory-lookup
change has separate native/LLVM differential and streaming/tar verification,
including exact decoded comparisons.

## Reproduction evidence

Apple M1 Max, macOS 26.7.1; Go 1.27.2 built from the repository benchmark
module; LLVM 23.1.3 C++ builds using system zlib 1.2.12. Meh uses the verified
`1b7290e9` compiler, native NEON pipeline, `-O2` and full static runtime/stdlib.
Its SHA-256 is
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`.
The baseline streaming source is `07216043`; the simultaneously tested memory
table-pointer change affects the linked binary but not the streaming source.
That tested library change is committed as `f72009c0`.

Adjacent TSVs contain all diagnostic and competitor medians. The archive
retains raw samples, runners, diagnostic source, build logs, source identities
and the original input manifest. Absolute temporary paths identify the runs,
not installation requirements. Paired intervals use 10,000 median resamples
with seed 20261018. There are 3,390 timed executions, with warmups additional.
No stream optimisation is claimed from this investigation.
