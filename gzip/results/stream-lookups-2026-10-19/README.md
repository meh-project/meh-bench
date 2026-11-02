# Reduce streaming table lookup overhead

This changes streaming inflate relative to `d68e12ed`. All variants use the
same verified native compiler, SHA-256
`26fbc5dda3d24f275f04320b14a5e3b76d8420239afb0916ea5ec60b5cf4eaaa`,
NEON, `-O2` and full static runtime/stdlib. The compiler, runtime, encoder,
memory decoder, copy kernels and buffer sizes are unchanged in this phase.

## Implementation

After validating a length or distance symbol, the reader loads the appropriate
RFC table's item address and reads its numeric entry directly. The state owns
these fixed 29-entry length and 30-entry distance tables throughout decoding.
Existing symbol checks prove each index is within its table before the raw
load. The extra-bit count is named once and reused by the fast bit reader and
its refill fallback. Length/distance bases are still read at their original
points, and error and metadata publication retain their previous order.

Addresses are fetched only when a new match needs them. Stored blocks,
literals and resumed match copies skip this work. Six static indexed-access
sites lose their repeated reference-count and bounds-check calls. The reader
shrinks by 84 instructions and 18 call sites; the complete ordinary and
coroutine instruction sections each shrink by 336 bytes. Frames grow from
640 to 656 bytes ordinarily and 2,592 to 2,608 bytes in a coroutine. No heap
buffer or object is added. Input, output and history remain 32 KiB each.

## Verification

The preceding boundary regression checks all 29 length codes, 30 distance
codes and both endpoints of their extra bits: 1,740 cases. Expected ranges
are derived arithmetically, independently of the decoder arrays. It fragments
the final compressed bytes, varies output chunks from one byte to 32 KiB,
checks caller offsets and sentinels, compares with the memory decoder and
rejects reserved length codes 286/287 and distance codes 30/31 before indexing.
Native, LLVM and native-coroutine runs pass with zero leaks.

Native and LLVM core raw/zlib/gzip differential, malformed/truncated,
secondary-Huffman, streaming metadata and tar checks pass. This includes the
existing 4,560 match and 196 stored-copy model cases and refill-error state
publication. The core driver omits the unchanged standalone guarded-copy and
compression-kernel programmes; their preceding coverage is unchanged.
A checked writer also compares every streamed byte with all 22 original
inputs inside a coroutine, with zero leaks.

Stripped and symbol-bearing ordinary/coroutine applications have identical
instruction sections. Memory-decode and compression controls retain identical
dumped section contents and addresses before/after. They receive no new speed
claim. Baseline and candidate applications are built against successive
library snapshots at the same source path, using the same compiler and flags.

## Experiments

The first version caches four item pointers at every `readInto` entry. Its
75-run checks show useful compressed-input gains, but stored random data
remains noisy, including a possible roughly 0.5% cost against one control.
It also performs unnecessary setup for stored blocks and resumed copies.
Frames grow by 32 bytes and ordinary RSS medians rise 16 KiB. This version is
not retained; its complete samples and validation remain in the evidence.

An untimed alternative puts nested raw address expressions directly at each
access. It restores the ordinary 640-byte frame but increases the coroutine
frame to 2,880 bytes. Naming the address and extra-bit count avoids this
scratch-space expansion. That refinement is the retained implementation.
The nested version passes correctness checks but supplies no timing cohort.
Frame size alone is not treated as proof of elapsed-time performance.

## Measurements

Hardware is Apple M1 Max, macOS 26.7.1. The ordinary fixture opens its source
before timing, then measures reader creation, source reads, complete decoding
and trailer/checksum verification through `io.Copy` to discard. Closing is
outside the interval. The coroutine fixture warms one worker, then times a
joined decode task with `MEHPROCS=1`, including spawn/join. This is application
work inside a coroutine; scheduler code is unchanged.

Baseline, candidate and an identical-file baseline control rotate after two
warmups per input. Every execution checks the decoded count and successful
trailer validation. Compiler, source, fixture, input and executable hashes are
guarded. No build, profile, disassembly or report overlaps timings. Paired 95%
intervals use 10,000 median resamples with seed 20261018.

Both final modes receive 75 runs on all 22 complete original inputs. Ordinary
random, grammar and xargs cases receive 375 runs; coroutine random, fields,
grammar and xargs also receive 375. Random's coroutine comparison receives a
further 1,875-run check because its small effects depend on the control.

The retained implementation saves 8.0% on mixed streaming, 9.9% on repeated
text and 11.9% on spreadsheet input. Joined-task streaming saves 6.4%, 9.2%
and 11.1% respectively. Ordinary RSS medians are unchanged on all 22 inputs;
coroutine medians fall 16 KiB on all 22. These page-sized process observations
do not establish a general heap saving; the implementation adds no allocation.

### Ordinary streaming

| Input | Before (ms) | After (ms) | Time change |
| --- | ---: | ---: | ---: |
| Mixed | 5.612 | 5.164 | -7.98% |
| Random | 3.987 | 3.982 | -0.13% |
| Compiler source | 12.886 | 11.702 | -9.19% |
| Repeated text | 5.844 | 5.264 | -9.92% |
| Spreadsheet | 10.940 | 9.640 | -11.88% |
| Period one | 6.366 | 5.892 | -7.45% |
| Period three | 6.245 | 5.805 | -7.05% |
| Period five | 6.464 | 6.024 | -6.81% |
| Period seven | 6.861 | 6.433 | -6.24% |

These are 75-run medians. Random has no established gain. All 22 rows and
paired intervals are in the [baseline comparison](demand-confirmed-baseline-candidate-paired.tsv)
and [duplicate-control comparison](demand-confirmed-control-candidate-paired.tsv).
The [375-run baseline](demand-extended-baseline-candidate-paired.tsv) and
[control](demand-extended-control-candidate-paired.tsv) checks retain the
ambiguous cases separately.

### Joined coroutine task

| Input | Before (ms) | After (ms) | Time change |
| --- | ---: | ---: | ---: |
| Mixed | 5.926 | 5.547 | -6.40% |
| Random | 4.365 | 4.358 | -0.16% |
| Compiler source | 15.369 | 13.968 | -9.12% |
| Repeated text | 6.274 | 5.694 | -9.24% |
| Spreadsheet | 12.577 | 11.181 | -11.10% |
| Period one | 6.801 | 6.279 | -7.68% |
| Period three | 6.564 | 6.101 | -7.05% |
| Period five | 6.720 | 6.378 | -5.09% |
| Period seven | 7.241 | 6.817 | -5.86% |

All 22 rows and intervals are in the
[baseline comparison](coroutine-demand-confirmed-baseline-candidate-paired.tsv)
and [control comparison](coroutine-demand-confirmed-control-candidate-paired.tsv).
[Extended baseline](coroutine-demand-extended-baseline-candidate-paired.tsv) and
[control](coroutine-demand-extended-control-candidate-paired.tsv) tables retain
the 375-run cases.

Random's 1,875-run medians are 4.370 / 4.372 / 4.377 ms for baseline,
candidate and duplicate control. Paired intervals disagree in direction:
-0.32% to -0.05% against baseline, +0.02% to +0.24% against control. A stable
random-input gain or loss is not established across both identical controls;
the record does not claim either. Earlier small positive control comparisons
are retained. No repeatable loss against both controls remains, and the tiny
grammar case likewise supplies no reliable speed claim.
[Long baseline check](coroutine-demand-random-confirm-baseline-candidate-paired.tsv),
[long control check](coroutine-demand-random-confirm-control-candidate-paired.tsv),
[baseline/control check](coroutine-demand-random-confirm-baseline-control-paired.tsv).

## Fresh random-input comparison

Seventy-five rotating runs per implementation, after two warmups, compare the
same eight-million-byte random input with freshly built Go 1.27.2 default gzip
and system zlib 1.2.12 level 6. LLVM 23.1.3 builds all C++ fixtures with `-O2`
and `-std=c++26`; Go builds the repository's benchmark module normally.
Compression policies are not interchangeable levels.

| Operation | Meh (ms) | Go (ms) | zlib (ms) |
| --- | ---: | ---: | ---: |
| Compress | 32.082 | 4.172 | 140.623 |
| Memory decode | 3.139 | 3.091 | 2.087 |
| Streaming decode | 4.051 | 2.069 | 1.453 |

Meh compression is 4.38 times faster than zlib, while Go is 7.69 times faster
than Meh. Memory decoding's median is 1.6% slower than Go; its paired interval
includes parity. Streaming takes 1.96 times Go's time and 2.79 times zlib's.
These mostly stored streams bypass the table lookup improvement.

| Operation | Meh RSS (MiB) | Go RSS (MiB) | zlib RSS (MiB) |
| --- | ---: | ---: | ---: |
| Compress | 21.484 | 31.656 | 24.906 |
| Memory decode | 16.828 | 28.812 | 24.750 |
| Streaming decode | 1.719 | 4.203 | 1.438 |

These are whole-process peak RSS medians, including runtime, input and
fixture buffering. Meh remains below Go in all three cases and below zlib
in compression and memory decode. Streaming RSS is about 0.28 MiB above zlib.

Compression and memory timers exclude file loading and output writing.
Streaming includes source reads and discards decoded output; zlib uses a
64 KiB buffer, Meh 32 KiB and Go `io.Copy(io.Discard, ...)`. Every memory
output's SHA-256 matches the original. Compressed output hashes are stable
per implementation and system gzip independently decodes their first
warmups. Streaming verifies the decoded count and trailer. Source, input,
compiler and executable guards pass. No build or other timing overlaps.
[Full summary](random-comparison-summary.tsv),
[paired ratios](random-comparison-paired.tsv),
[versions](reference-versions.txt).

## Evidence

The archive (`evidence.tar.gz`; see [archive inventory](../../../selfhost/results/raw-archives.tsv)) retains scripts, source snapshots, all valid
samples, guards, validation/build logs, disassembly and both discarded
source shapes. `demand-*` and `coroutine-demand-*` identify the retained
implementation; unprefixed and `coroutine-*` cohorts without `demand` belong
to the first, eager-cache trial. `random-comparison` uses the retained code.
No timed execution is discarded. The fourteen cohorts contain 45,810 timed
executions; the nested-expression trial is untimed.

[Sample counts](sample-counts.tsv), [input identities](inputs.tsv),
[code identities](code-identities.tsv), [reader counts](reader-code.tsv) and
[unchanged control sections](unchanged-sections.tsv) are available directly.
[SHA256SUMS](SHA256SUMS) covers every published file except the manifest itself.
Generated binaries, copied input data and build caches are omitted.
