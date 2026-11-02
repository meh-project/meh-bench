# Prefix-gated batched match comparisons

Production code is unchanged. Comparing 64 bytes with several NEON registers
helps an isolated long-match kernel, but the gated implementations lose to the
scalar C control in whole-file compression. A fresh repeated-text comparison
also loses to both Go and zlib, so the tradeoff fails the acceptance rule.

## Method and correctness

Measured on Apple M1 Max, Darwin/arm64, using the verified compiler from the
automatic-inlining phase (SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`).
Production sources are at `b9b338f6`. Private full static runtime/library builds
use `-O2` and the NEON compiler pipeline. Only the private DEFLATE raw matcher
is replaced by a C implementation; no input classifier is added.

Variants are the production Meh baseline, scalar C with the existing eight-word
unroll (`c64`), and 64-byte NEON batches preceded by scalar 8- or 16-byte gates
(`prefix8`, `prefix16`). Each batch combines four vector comparisons before
checking for a mismatch. A cold path identifies its first differing byte.
All variants preserve exact match lengths and compressed bytes.

Five C variants, including an ungated vector batch and a general-register
batch, pass 10,341 guarded reference cases each. These cover limits 0–258,
short overlapping distances, window-edge distances and every mismatch position.
Fifteen rotating repeats on all 22 gzip inputs pass output-hash and decode
checks. Four selected inputs then receive 75 rotating repeats per variant,
five times the pilot count. Each cohort has two warm-ups per input/variant.
Source, compiler, executable and input hashes are checked before and after.

## Whole-file results

Medians in milliseconds from the 75-repeat cohort:

| Input | Meh | Scalar C | 8-byte gate | 16-byte gate |
| --- | ---: | ---: | ---: | ---: |
| Mixed | 44.047 | 42.521 | 43.021 | 43.044 |
| Source | 58.352 | 56.654 | 56.736 | 56.637 |
| Repeated text | 55.631 | 53.496 | 54.252 | 54.235 |
| Period three | 54.731 | 52.469 | 53.208 | 53.327 |

The 16-byte gate takes 1.23%, 1.38% and 1.64% more time than scalar C on
mixed, text and period-three inputs. Their paired median changes have 95%
bootstrap intervals of [1.05%, 1.47%], [1.01%, 1.60%] and [1.24%, 1.94%].
Source's paired interval spans zero. Bootstrap intervals resample the 75
per-round percentage changes 10,000 times with seed 20261018; they describe
this cohort and do not eliminate systematic effects. No identical-file
control was run in this phase. Raw samples and all paired comparisons are
included. The 16-byte variant adds one 16 KiB median RSS page on these four
inputs; the 8-byte variant matches scalar C's medians.

A separate fresh 15-repeat comparison on repeated text measures the 16-byte
variant at 54.335 ms, zlib 1.2.12 level 6 at 18.717 ms, and Go 1.27.2's default
at 10.758 ms. Output sizes are respectively 33,423, 31,231 and 31,494 bytes.
The Go/zlib executable hashes are retained and link to the previously recorded
[reference implementations](../competition-2026-10-18/README.md). These are
distinct encoders; only the private Meh variants promise byte-identical output.

## Registers, prefixes and available work

Focused kernels use Clang 23.1.3 with `-O2 -fno-vectorize
-fno-slp-vectorize` to keep the general-register control scalar. Each sample
performs three million checked calls; there are 15 rotating repeats and two
warm-ups for each case/variant. Codec C builds use their ordinary `-O2` flags.
The 16-byte gate receives correctness and codec tests, but no focused timing.

For a full 258-byte match at distance 64, scalar C takes 25.607 ms, ungated
NEON 18.980 ms (25.9% less), and the 8-byte gate 20.853 ms (18.6% less).
A mismatch at byte four takes 4.760, 6.706 and 4.753 ms respectively: the gate
protects this early exit. At byte 127 the gated version is slower than scalar.
The general-register batch loses on full 258-byte matches (26.765 ms).
Disassembly shows its six saved general registers and 48-byte frame, while
the vector batch uses caller-saved registers without a stack frame. The vector
result is reduced to one scalar mask per batch; its cold path reuses loaded
data. These observations explain implementation differences, without claiming
to identify the cause of every whole-file timing change.

A separate untimed diagnostic counts actual returned lengths on all 22 inputs.
Source has 435,192 raw matcher calls; 362,461 (83.3%) return before 16 bytes.
Only 3,127 reach 64 bytes. Repeated text has 62,040 calls, of which 62,010
reach 258 bytes. Random input never calls this matcher. Every diagnostic
output decodes correctly and matches the production encoder's bytes.

Multiplying the hot-data kernel cost by the repeated-text call count suggests
roughly 0.53 ms of scalar comparison work, and about 0.10 ms potential saving
with the 8-byte gate, in a roughly 53 ms codec run. This is a projection from
kernel timings, not a measured component time. It explains why a large kernel
gain need not produce a useful codec gain. Actual match prefixes distinguish
these workloads better than the first 256 file bytes, but a predictor cannot
create a large saving in a component with little total work. Further work
should measure the remaining costs before adding a dispatch policy.

## Evidence

TSV files retain pilot, confirmation, kernel, paired, distribution and fresh
competition results. `evidence.tar.gz` contains sources, build/measurement
scripts, logs, disassembly and source manifests; temporary binaries and caches
are excluded. Scripts retain original temporary paths. An initial diagnostic
build collected neighbouring test C files and failed to link; its log is
retained. Moving the fixture into an isolated directory fixed the build.
The profiling source was restored before the final manifest check passed.
No installed tools, compiler sources or production codec sources changed.
