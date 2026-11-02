# Fix native buffer ownership

This is a compiler correctness repair discovered while extending the streaming
inflate tests after `c5ee98bc`. It changes neither the codec algorithms nor the
runtime buffer implementation. No new codec speed gain is claimed.

## Repair

The native backend treated the built-in `buffer.freeze()` result as borrowed
because that built-in has no ordinary function signature. Freezing already
transfers the buffer's storage into a fresh managed byte list. The extra retain
prevented its header and backing storage from being released. The backend now
recognises that result as owned, matching LLVM. The check includes the receiver
type and argument count, so user methods named `freeze` keep their declared
ownership.

The native `buffer.append` path also failed to release owned byte-list
temporaries after copying them. It now preserves the argument across the call
and uses the existing collection-temporary cleanup helper. Borrowed arguments
and manual ownership retain their existing handling, matching LLVM.

A one-byte freeze previously left two tracked list allocations totalling
65 logical bytes; it now leaves none. Correcting freeze alone exposed another
four allocations totalling 135 bytes in the existing buffer fixture, from
temporary append arguments. The complete repair eliminates both leaks.
Logical leak-report bytes do not measure the full reserved buffer capacity.

## Verification

The new ownership fixture checks local assignment and overwrite, empty and
discarded results, temporary length and argument uses, class fields, scalar
and tuple returns, buffer reuse and destruction, borrowed values and a user
method named `freeze`. It runs directly and in a joined coroutine. It and the
existing buffer fixture are registered in the memory suite.

Seven relevant native lifetime/collection fixtures pass with zero leaks. The
existing buffer and new ownership fixtures also pass with LLVM and zero leaks.
The old compiler reproduces the new fixture's leak; a freeze-only intermediate
still reproduces the append leak. Native and LLVM static-library ABI checks
pass, including buffer exports and managed ownership.

The forthcoming streaming-table regression passes all 1,740 length/distance
endpoint cases and four reserved-code cases in native, LLVM and native
coroutine modes, with zero leaks. Its encoder originally exposed the freeze
leak. Its source and validation logs are retained here; this compiler repair
does not change the streaming decoder.

Repeated compression also passes strict zero-leak checks on all three inputs,
both directly and inside a coroutine. Every encoded byte in each of 256
operations is checked, and the reference is decoded and checked beforehand.
Instrumentation runs are correctness checks and are excluded from timings.

Three native self-host generations have identical instruction sections.
Generations two and three also match using the repository's normalised binary
comparison. Compiler and library source guards pass. The second generation is
used for final application builds; its SHA-256 is
`26fbc5dda3d24f275f04320b14a5e3b76d8420239afb0916ea5ec60b5cf4eaaa`.
The baseline compiler is the preceding verified native compiler, SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`.
The candidate is built from `c5ee98bc` plus this ownership repair. Both build
applications against the same unchanged `c5ee98bc` library snapshot.

## Compression checks

Measurements use Apple M1 Max, macOS 26.7.1, the native NEON pipeline, `-O2`
and full static runtime/stdlib. Baseline, candidate and a duplicate baseline
control rotate after two warmups per input. Sources, inputs, executables and
compilers are guarded. No build, profile or report overlaps timings. Paired
95% intervals use 10,000 median resamples with seed 20261018.

The canonical compression timer covers `gzip.Gzip`, excluding file loading and
output writing. All 22 complete original inputs receive 75 paired runs after
a 15-run pilot. Six possible small losses receive a separate 375-run check:
compiler source, both Aozora texts, spreadsheet, `xargs.1` and ORACC text.
Those losses do not repeat against both controls; their extended paired
intervals all cross zero. Remaining 75-run cells also establish no repeatable
loss against both controls. This does not prove zero cost on all workloads.

Mixed compression is 43.287 / 43.286 ms before/after, and repeated text is
54.605 / 54.599 ms. Encoded bytes match the baseline on every execution, and
system gzip independently decodes each variant during its first warmup.
Single-operation process RSS medians rise by 16 KiB on all 22 inputs. No
single-operation memory saving is claimed.

[75-run comparison](compress-confirmed-baseline-candidate-paired.tsv),
[duplicate-control comparison](compress-confirmed-control-candidate-paired.tsv),
[375-run comparison](compress-extended-baseline-candidate-paired.tsv),
[extended duplicate-control comparison](compress-extended-control-candidate-paired.tsv).

## Repeated-operation memory

The diagnostic batch performs 256 independent gzip compressions of a 64 KiB
prefix: 16 MiB processed per execution, with the normal per-call setup cost.
Every result is compared byte for byte inside the interval. The initial
reference compression and decode, input loading and output writing are
outside it. These batch times include checking and are separate from the
canonical compression benchmark above.

Fifteen rotating paired runs give the following whole-process peak RSS
medians. They measure this workload, including input/reference data and
runtime, rather than intrinsic codec workspace.

| Input prefix | Before (MiB) | After (MiB) | RSS change | Checked batch before/after (ms) |
| --- | ---: | ---: | ---: | ---: |
| Mixed | 7.391 | 3.375 | -54.3% | 736.843 / 740.135 |
| Random | 23.438 | 3.484 | -85.1% | 905.987 / 901.617 |
| Text | 7.391 | 3.375 | -54.3% | 692.388 / 693.241 |

Batch-time changes are small and inconsistent between controls in this
15-run diagnostic. They establish neither a batch speed gain nor precise
zero overhead. The retained change fixes incorrect ownership independently
of these timings. No coroutine speed or scheduler improvement is claimed.

[Batch comparison](repeat-pilot-baseline-candidate-paired.tsv),
[batch duplicate-control comparison](repeat-pilot-control-candidate-paired.tsv).

## Evidence

Ordinary streaming, joined-task streaming and memory-decode executables have
identical instruction sections before/after. The compression instruction
section shrinks by 12 bytes. An initial comparison copied controls built
against a different library path; these are rebuilt against matching source
paths before any measurement. The final
[code identities](code-identities.tsv) describe the matching builds.

The archive (`evidence.tar.gz`; see [archive inventory](../../../../selfhost/results/raw-archives.tsv)) includes drivers, fixture and source snapshots,
build and validation logs, raw samples, guards, self-host evidence and the
freeze-only diagnostic. It excludes generated executables, caches and copied
input data. Timing metrics printed during leak checks, including checks that
overlapped builds, are excluded from every timing cohort. The four valid
cohorts contain 12,825 timed executions; none is discarded.
[Sample counts](sample-counts.tsv) and [input identities](inputs.tsv) are
available directly. [SHA256SUMS](SHA256SUMS) covers every published file except
the manifest itself.
