# Measure bounded 128-bit NEON match comparison

Keep the current portable Meh matcher. Two private Arm64 NEON prototypes are
correct and sometimes faster in focused kernels, but ordinary scalar C still
wins on mixed and repetitive gzip input. The experiment identifies useful
headroom without adding a C bridge, intrinsic or target-specific codec to
production.

## Implementations and method

The production baseline is `affe96d4`, including batched match insertion and
the improved automatic inliner. The compiler is the verified native third
generation, SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`.
Every variant uses that compiler, `-O2`, the NEON pipeline and full static
runtime/stdlib. A private stdlib copy keeps identical import paths across
variants; fresh isolated runtime caches prevent stale native objects.
The C compiler is Homebrew Clang 23.1.3. Host: Apple M1 Max, macOS 26.7.1.

- **Meh:** existing eight-word unroll, eight-byte tail and bounded byte tail.
- **C64:** scalar C port of that 64-byte unroll and eight-byte tail, with
  pointer bases and an equivalent direct byte comparison for immutable input.
- **NEON16:** two direct 128-bit loads compare sixteen byte positions at once.
  Byte equality produces a packed four-bit-per-byte mask; scalar trailing-zero
  count locates the first differing byte. The bounded word/byte tails stay scalar.
- **NEON64:** the same comparison unrolled over four sixteen-byte groups before
  advancing the outer loop by 64 bytes, then the NEON16/scalar tails.

All three C versions use the same private bridge and scalar tails. Comparing
C64 with the NEON versions separates wider matching from the C port's scalar
expression structure and compiler code generation. The C implementation has
a weak definition because this full-static diagnostic build collects its source
for both runtime and library; both copies contain the same implementation.
This bridge is confined to the private experiment.

Inspection of the actual runtime archives confirms scalar loads in C64 and
`ldr q`, `cmeq.16b`, `shrn.8b` and one `fmov` of the compact result per
sixteen-byte comparison in NEON16. Inputs load directly from memory into SIMD
registers; no integer-to-SIMD staging or bytewise mismatch rescan is needed.
The unrolled object contains four such groups. These instruction counts do
not measure individual instruction latency or isolate layout effects.

## Whole-file gzip

An initial three-way pilot uses fifteen rotating repeats on all 22 existing
inputs, with two warmups per variant/input. The subsequent **75-repeat**
four-way cohort includes both NEON variants on all 22 inputs. Timings cover
the compression API and exclude fixture file I/O. No builds, profiling or
other agent timings overlap. Every sample is retained.

| Input | Meh ms | C64 ms | NEON16 ms | NEON64 ms |
| --- | ---: | ---: | ---: | ---: |
| Mixed | 43.175 | 41.656 | 42.191 | 42.213 |
| Random | 30.878 | 30.850 | 30.775 | 30.807 |
| Compiler source | 56.858 | 55.026 | 54.469 | 54.827 |
| Repeated paragraph | 54.598 | 52.360 | 53.245 | 53.181 |
| Repeating A | 54.116 | 51.773 | 52.561 | 52.498 |
| Repeating ABC | 53.717 | 51.422 | 52.273 | 52.108 |
| Repeating ABCDE | 53.757 | 51.454 | 52.271 | 52.147 |
| Repeating ABCDEFG | 53.749 | 51.465 | 52.217 | 52.070 |

Against C64, NEON64 takes **1.34% more time on mixed input** and **1.57% more
on repeated paragraph**. Their paired-median bootstrap 95% intervals are
respectively +1.285% to +1.538% and +1.032% to +1.766%. Compiler-source input
improves by 0.36% with NEON64 and 1.01% with NEON16, so this is workload dependent.
Other inputs and both better/worse tails remain in the complete tables.
Bootstrap intervals use 10,000 paired resamples and seed 20261018.

Seventy-five same-file four-label controls on mixed and periodic ABC use the
exact C64 executable for every label. For the nominal C64/NEON64 comparison,
median differences are +0.03% and -0.09%; both paired intervals span zero.
The observed matched-input regressions exceed those controls.

C64 alone reduces time versus Meh by 3.52% on mixed, 4.10% on repeated text
and 3.22% on compiler source. Those gains demonstrate headroom in ordinary
word matching and address/tail handling; they are not evidence of a SIMD gain.
The C prototypes remain private. Further portable Meh/source or compiler
improvements can use the scalar port as a diagnostic target.

All compressed hashes match the production baseline on every execution.
System gzip independently decodes the first warmup for every variant/input
to the original bytes. Source, compiler, executable and input hashes pass at
the start and end of each cohort. Median process RSS is one 16 KiB page higher
for both NEON variants than C64 on all 22 inputs. The record makes no claim
about the exact cause of those pages or intrinsic codec workspace.

## Focused kernels and bounds

Six diagnostic kernels each make three million calls, with fifteen rotating
repeats and two warmups per C implementation. A separate byte reference
checks the expected checksum. Representative median times are:

| Match case | C64 ms | NEON16 ms | NEON64 ms |
| --- | ---: | ---: | ---: |
| 8 bytes, full match, distance 64 | 6.596 | 6.552 | 7.471 |
| 16 bytes, full match, distance 64 | 9.479 | 6.694 | 7.630 |
| 258 bytes, full match, distance 64 | 25.321 | 25.112 | 23.373 |
| 258 bytes, mismatch at 4, distance 64 | 4.714 | 4.747 | 4.729 |
| 258 bytes, mismatch at 127, distance 64 | 13.067 | 13.085 | 10.854 |
| 258 bytes, full match, distance 1 | 25.386 | 25.666 | 23.644 |

The simple sixteen-byte loop cuts the full sixteen-byte kernel time by 29.4%.
The unrolled version cuts the full 258-byte kernel by 7.7% and the mismatch-at-127
kernel by 16.9%. The eight-byte case regresses with the larger unrolled helper.
Register transfers therefore do not prevent every gain, but these constant-data
kernels do not establish whole-codec throughput. Match distributions and code
layout remain relevant; this trial does not attribute the precise cause of
the end-to-end differences.

Every C implementation matches an independent byte-by-byte reference across
**10,341 cases**, including limits zero through 258, unaligned addresses,
short/overlapping distances, 32 KiB distances and every mismatch position in
full-length matches. Guard pages immediately follow short inputs. All checks
pass with the same Clang used for the measured native helpers. The production
matcher and its permanent regression stay unchanged.

The complete record contains 8,460 timed observations and 360 validated warmups
across the pilot, main cohort, controls and focused kernels. Raw tables retain
nanoseconds, peak process bytes, p95 and compressed sizes. At fifteen repeats,
nearest-rank p95 is the maximum. `evidence.tar.gz` preserves private sources,
exact drivers, build/check logs, source and program manifests, tool versions,
section sizes and disassembly. Binaries, caches and the full stdlib copy are
omitted. `SHA256SUMS` covers every published file.
