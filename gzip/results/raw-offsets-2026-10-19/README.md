# ARM64 constant raw-offset lowering

This compiler-only change folds aligned literal byte offsets into ARM64 scalar
raw loads/stores, including volatile accesses. It accepts scaled offsets
0..4095 and restricts store values to integer locals or literals so the base
address survives value emission. Other expressions and TSAN retain the existing
path. No codec, buffer-size or scheduler source changes are measured here.

On complete mixed input, memory decoding falls from 4.137 to 4.008 ms (3.12%),
ordinary streaming from 5.107 to 4.180 ms (18.15%), and coroutine streaming from
5.705 to 4.526 ms (20.67%). These are elapsed-time reductions. The change does
not establish a compression speedup across the corpus.

## Method and provenance

Hardware is an Apple M1 Max running macOS 26.7.1.

Both applications use the identical private library at code endpoint `43671991`,
NEON, `-O2`, the full runtime and static runtime/stdlib linkage. Documentation
commits `55ff6774` and `4308ba98` add prior evidence, without changing this
library endpoint. The baseline uses the previously verified buffer-ownership
compiler; the candidate uses that compiler lineage plus the attached raw-offset
patch. Compiler SHA-256 identities are:

- Baseline: `26fbc5dda3d24f275f04320b14a5e3b76d8420239afb0916ea5ec60b5cf4eaaa`
- Candidate: `bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`

The confirmation covers 22 complete original inputs in four modes, each with
two warmups and 75 rounds of baseline, candidate and identical-executable
baseline control, rotating order. It retains 19,800 timed executions and 528
warmups. All timing jobs run sequentially, with builds, tests and reporting
outside their intervals. No samples are discarded. A preliminary 15-round pilot
over five complete inputs and four modes retains another 900 timed executions
and 120 warmups; its raw data and reports remain separate from confirmation and
follow-up. Saved build/program hashes are checked before fresh run guards,
and all compiler/library/fixture/input/
programme/driver/manifest identities are checked again at completion.

Memory decoding preloads compressed bytes and times complete `gzip.Gunzip`;
output writing and per-run SHA-256 comparison are outside its interval.
Streaming opens the source before timing and measures reader creation, source
reads and complete `io.Copy` to discard, including gzip trailer verification.
Coroutine streaming warms a worker and times the same decode inside a spawned
and joined task with `MEHPROCS=1`. Closing is outside both intervals.
Compression times the fixture's complete encoding, checks identical encoded
SHA-256 across programmes and runs, and independently decodes each initial
variant/input output with system gzip. Every run requires exact metrics and
output shapes, successful completion and the expected byte count.

The paired reports retain median percentage changes and 10,000-resample
bootstrap 95% intervals, seed 20261018, against both controls. These paired
changes can differ from the change between separate elapsed-time medians.
The summary includes both measures, control drift and RSS.

## Retained result and follow-up

Across 88 mode/input comparisons, paired intervals show gains against both
controls on 19 memory inputs, 19 ordinary-streaming inputs, 20 coroutine inputs
and three compression inputs. No loss is confirmed against both controls.
Eleven comparisons have a positive paired or unpaired estimate against at least
one control and are examined by the separately retained 375-round follow-up.
The other 16 comparisons are inconclusive with nonpositive estimates.
Compression periodic-7 shows a positive interval against
one control only; ordinary-streaming xargs has a baseline interval touching zero.
The main cohort alone does not settle these small differences.

The 375-round follow-up retains 12,375 timed executions and 66 warmups across
all 11 flagged comparisons: one memory, three ordinary-streaming and seven
compression inputs. All guards pass. Every paired median is nonpositive
against both controls; no 95% interval lies above zero against either control.
The earlier periodic-7 compression loss against one control does not repeat.
Several tiny positive changes between separate elapsed-time medians persist,
while their paired estimates are zero or negative and intervals include zero.
This supports no repeatable regression in these observations, rather than a
claim that every input improves or that all possible losses are excluded.
The compiler change is retained on this evidence. The small positive changes
between separate medians remain inconclusive; no same-input competitor
exception is required by the confirmed-regression gate.

| Follow-up mode/input | Paired change vs baseline (95% interval) | Paired change vs control (95% interval) |
| --- | ---: | ---: |
| memory/random.input | 0.000% [-0.446, 0.457] | -0.322% [-0.785, 0.132] |
| stream/fields.c | -0.474% [-0.962, 0.000] | -0.703% [-1.205, -0.236] |
| stream/grammar.lsp | 0.000% [-0.843, 0.594] | -0.287% [-0.586, 0.287] |
| stream/xargs.1 | -0.277% [-0.557, 0.285] | -0.551% [-0.840, 0.000] |
| compress/random.input | -0.193% [-0.398, 0.046] | -0.246% [-0.521, -0.080] |
| compress/text.input | -0.096% [-0.255, 0.052] | -0.133% [-0.226, -0.002] |
| compress/fields.c | -0.067% [-0.269, 0.068] | -0.032% [-0.203, 0.132] |
| compress/sum | -0.209% [-0.606, 0.167] | -0.294% [-0.704, 0.156] |
| compress/xargs.1 | -0.149% [-0.334, 0.220] | -0.026% [-0.373, 0.220] |
| compress/periodic-1.input | -0.038% [-0.161, 0.041] | -0.031% [-0.152, 0.093] |
| compress/periodic-7.input | -0.056% [-0.183, 0.076] | -0.097% [-0.203, 0.006] |

All per-input medians, paired intervals, control comparisons and absolute peak
RSS are in `raw-offset-confirmed-summary.tsv`; raw samples and separate paired
reports accompany it. Peak RSS changes by +16 KiB on memory inputs, -16 KiB on
ordinary streaming and compression inputs, and 0 or +16 KiB on coroutine inputs.
These are process observations, rather than proof of a general heap change.

## Correctness and code generation

The native three-generation compiler fixpoint passes. Native and LLVM full
gzip differential and tar checks pass, alongside raw volatile, generic raw
scalar and scalar-helper toolchain checks. Raw coroutine checks pass with one
and four workers and strict zero leaks. A separately built checker compares
every decoded coroutine-streamed byte against all 22 complete originals;
every check passes with zero leaks. The timed discard writer itself compares
counts, rather than individual bytes.

The emitter review found no concrete correctness issue: accepted value emission
uses only x0, scalar caches start at x11, TSAN preserves hooks, immediate bounds
and alignment match the encoding, and address/value evaluation order is retained.
The independent review is included. Boundary/call-order fixture coverage is
in the production patch and recorded toolchain logs.

The stored/match/Huffman/bit helpers shrink respectively from 430 to 294,
454 to 318, 372 to 308 and 195 to 159 instructions. Whole streaming text shrinks
from 207,692 to 203,700 bytes. Code identities and assembly are retained.
These code-size results alone do not establish elapsed-time improvement.

## Evidence

Adjacent tables retain corpus identities, raw samples, paired reports, guards,
programme/code identities and summaries. `evidence.tar.gz` includes measurement,
build and reporting drivers; the shared private library and candidate compiler
sources; fixtures; compiler-fixpoint and correctness logs; assembly; reviews;
and the reviewed production patch. Executables, caches, copied inputs and
output files are excluded. `SHA256SUMS` covers every published file except itself.
The private experiment remains intact; staging does not remove inputs or caches.
