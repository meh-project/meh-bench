# Lower and inline leading-zero counts on ARM64

The direct backend now lowers the existing `rawClz8/16/32/64` primitives.
Arguments and results remain `uint64`; narrow lanes truncate their input and
zero returns the lane width. The bounded scalar inliner accepts the closed
expression `int64(rawClz64(uint64(argument)))` when its argument meets the
existing scratch-free expression rules. Same-source, integer parameter/result,
single-return, argument and node limits remain in force. Side-effecting actual
arguments, narrow CLZ wrappers and protected builds retain ordinary calls.

Apple M1 Max, Darwin/arm64, macOS 26.7.1. The standalone `clz_math.meh` diagnostic
performs eight million calls and checks a checksum calculated independently
with a Go shift loop. Both variants use NEON, balanced optimisation, the same
source, a shared private cache and full static runtime/stdlib. Its baseline
compiler already lowers CLZ but does not inline this expression: this isolates
the inlining change, since the preceding accepted compiler cannot build the
native CLZ fixture. This is a CLZ-heavy kernel, not a general gzip speed claim.

The first cohort contains 51 alternating pairs after two warmups per variant:

| Metric | Baseline | Candidate |
| --- | ---: | ---: |
| Median | 18.483 ms | 9.639 ms |
| Nearest-rank p95 | 19.307 ms | 10.315 ms |
| Median process peak RSS | 1,490,944 bytes | 1,490,944 bytes |

That is 47.9% lower median time, with equal median RSS. Every execution checks
the checksum, exit status, exact ordinary output and empty stderr. No samples
are discarded. Timings exclude builds and profiling.

A second cohort rebuilds with the final self-hosted compiler in a fresh shared
cache and repeats all 51 alternating pairs after two warmups per variant:

| Metric | Baseline | Candidate |
| --- | ---: | ---: |
| Median | 18.504 ms | 9.649 ms |
| Nearest-rank p95 | 19.118 ms | 10.091 ms |
| Median/max process peak RSS | 1,490,944 bytes | 1,507,328 bytes |

The median reduction repeats at 47.9%. All 51 pairs favour the candidate in
both cohorts. A further 51-pair control runs the identical final candidate
binary under both labels: medians are 9.633 / 9.631 ms, a 0.02% difference,
with identical RSS. The final cohort's candidate RSS is one 16 KiB page higher;
the first cohort had equal medians. This change establishes no memory saving.
Object inspection shows the same loop instructions and frame, except that
the helper's `BL` becomes one `CLZ` instruction.

The general suite compares the preceding verified compiler (`3dabee6a` sources)
against the final compiler, with matching source/stdlib snapshots, balanced
optimisation and full static libraries. NEON is selected for both native
variants; LLVM uses its normal pipeline. Nine fixtures pass exact-output and
empty-stderr validation, then seven rotating samples of five executions each:

| Fixture | Baseline native wall ms | Final native wall ms | Final LLVM wall ms |
| --- | ---: | ---: | ---: |
| Integer loop | 98 | 98 | 128 |
| Float maths | 58 | 60 | 96 |
| String scan | 28 | 28 | 28 |
| Interface dispatch | 68 | 68 | 164 |
| Numeric arrays | 92 | 92 | 92 |
| Numeric maps | 4 | 4 | 214 |
| Numeric C calls | 116 | 116 | 160 |
| Record parsing | 34 | 34 | 202 |
| Formatter round trips | 84 | 84 | 158 |

These are BSD-time batch medians per execution, including process overhead,
with 2 ms resolution after dividing five-execution batches. Float maths has
equal 56 ms user-time medians despite the 2 ms wall difference. Eight of nine
native user-time medians match; numeric C calls are 114 / 112 ms. This provides
no clear general regression or broad speed gain. Raw records retain all 945
executions, separate CPU/wall medians and process RSS. An initial sandbox run
compiled successfully but BSD time could not read host counters; the full run
uses authorised host access. A status guard then caught newly written result
documentation. The original status is retained; all compiler/library hashes
and the source patch were verified unchanged before refreshing only that
status snapshot and measuring.

All twelve coroutine diagnostics and all three gzip tools produce identical
normalised executables with the preceding and final verified compilers, using
one common cache path for each matched pair. This phase therefore adds no
performance gain to those existing workloads.

Two private gzip experiments replaced the distance index, or both length and
distance indices, with CLZ arithmetic. Native and LLVM exhaustively agree with
independent DEFLATE base tables on all 33,024 valid inputs across six function
implementations. Three-way rotating measurements cover four internal inputs
and fourteen pinned corpus files, with fifteen repeats and two warmups each.
The sums of input medians are 487.074 ms baseline, 486.797 ms distance-only and
486.801 ms combined: about 0.06% either way. A 51-repeat follow-up on random,
source, Japanese text and manual-page inputs does not establish a useful gain.
Every compressed output matches across variants, and system gzip independently
decodes it to the original bytes. The production codecs remain unchanged.

A separate register-cache trial is also rejected: its mixed scalar kernel
changes from 18.905 to 19.121 ms, with median RSS increasing by 16 KiB. Its
codec measurements remain effectively flat. The final change does not extend
register-cache eligibility. The one-page RSS differences in the private codec
trials do not establish a codec-workspace saving.

The permanent CLZ regression checks zero, powers and their neighbours,
exhaustive low 16-bit values and high-bit contamination against a shift-loop
reference. Stack, locals, NEON and LLVM pass, plus native/LLVM coroutine cases
at one/four workers with arena/private stacks and zero managed leaks. Object
checks require CLZ instructions, removed eligible helper calls and retained
fallback calls; debug, profiling, UBSan and TSan retain the calls. Existing
scalar-inlining regressions pass, including coroutine and source-labelled
division traps. Existing parameter/local-cache checks pass with their stack
pipeline. An initial default-NEON invocation fails an older stack-home assertion;
baseline and candidate emit identical instructions for that function.

A fresh three-generation native compiler reaches a fixpoint, with compiler
and library source guards unchanged. Normalised second/third SHA-256:
`db738deff9374cf8e0126cab80432738aa0a0b0100e234126dc5090c4fd39e2f`.

Raw tables retain nanoseconds and process peak bytes. The evidence archive
retains drivers, source snapshots, hashes, assembly and build/check logs,
including rejected trials and setup failures. Binaries, full source trees and
caches are omitted. No frozen generation, installed toolchain, version or tag
changes; no Linux execution claim is made.
