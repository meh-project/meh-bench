# Borrow stable lists during literal integer appends

The ARM64 backend omits an otherwise redundant retain/release pair when appending
an integer literal to a local list, or to a list field of a local class reference.
The literal cannot replace the owner while its value is evaluated. Other values,
globals, indexed owners, temporary owners and ThreadSanitizer user functions keep
the existing path. Commit `db9aa875` changes two compiler files and leaves the
library alone; [candidate.patch](candidate.patch) records the compiler change.

All 22 compression inputs improve under both interval estimates, with paired
elapsed-time reductions of 1.0–37.5%. These gains are measured against the library
that already initialises compression scratch buffers once. They are separate
matched measurements, not percentages multiplied with the preceding scratch gain.

| Compression input | Baseline median | Candidate median | Paired change, 95% interval |
| --- | ---: | ---: | ---: |
| mixed | 41.5380 ms | 40.8635 ms | −1.5842% [−1.6213, −1.5403] |
| source | 55.3240 ms | 54.7460 ms | −1.0103% [−1.0454, −0.9535] |
| cp.html | 2.7100 ms | 2.0760 ms | −23.3728% [−23.5402, −23.2672] |
| fields.c | 2.0260 ms | 1.3920 ms | −31.1524% [−31.3089, −31.0076] |
| grammar.lsp | 1.6880 ms | 1.0535 ms | −37.5001% [−37.7156, −37.3325] |
| ptt5 | 14.3350 ms | 13.7060 ms | −4.3842% [−4.4801, −4.2711] |
| sum | 3.8530 ms | 3.2200 ms | −16.5232% [−16.6537, −16.1040] |

## Decoder uncertainty and retention

The assessment uses 67 original cohorts and 21 longer follow-ups separately.
Nineteen memory, 14 ordinary-streaming and 15 coroutine-streaming inputs have
negative paired intervals. No aggregate paired or pooled interval establishes a
loss. Mixed memory decoding is −0.0622% [−0.2027, +0.0754], ordinary streaming
+0.0252% [−0.1135, +0.1261], and coroutine streaming −0.0358%
[−0.1189, +0.0240]. These mixed-input decoder changes remain inconclusive.

Two secondary cross-role paired intervals remain positive after follow-up:
ordinary random C1/B1 is +0.1214% [+0.0343, +0.2400], and ordinary periodic-1
C2/B2 is +0.0914% [+0.0181, +0.1639]. Their pooled-ratio intervals include zero,
as do the aggregate assessments. Eight follow-up cohorts retain some positive
primary/cross-role point estimate. The predeclared policy runs each selected
cohort once at 420 rounds; it does not repeat indefinitely until points turn
negative. All secondary comparisons and calibrations are retained. Intervals
are individual estimates, not simultaneous guarantees over all comparisons.

The candidate is retained for its consistent compression gains and absence of
a confirmed aggregate decoder loss. This does not prove equivalence or rule out
small decoder regressions. [assessment-primary-summary.tsv](assessment-primary-summary.tsv)
retains all 88 assessment rows with collection provenance; the original and
follow-up reports remain separate. Compression, ordinary streaming and coroutine
RSS medians stay unchanged. Memory-decoding medians rise 16 KiB on every input.
These are whole-process observations, not a heap accounting claim.

## Controlled measurement

Both variants use the same library snapshot at `2d95d6ce`. The production
baseline compiler SHA-256 is
`bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`;
the candidate's second-generation compiler is
`15438d4c36a7a8ab24d5cba45f2b046f6c6115ea39a6df7111206e8b607e0bbe`.
It reaches a three-generation native fixpoint. Only the two recorded compiler
files differ; the earlier variable-offset experiments are absent.

All 12 applications use NEON, `-O2`, full static linkage and the same neutral
cache, library staging, fixture and output paths across variants. Copies retain
their original signatures and are checked byte for byte. Programme file sizes
stay unchanged, including the 340,016-byte compression executable. Separate
exact-streaming and exact-coroutine applications check decoded bytes outside
the timed applications, whose streaming oracles check counts and trailers.

The initial 88 cohorts cover 22 inputs in four modes, with 84 measured rounds
after 12 warmups. Every positive primary/cross-role point under either estimator
selects a separate 420-round follow-up: 21 cohorts. In total there are 64,848
measured calls and 5,232 warmups. Four roles share two physical executables;
the 12-round schedule balances positions and all directed role predecessors.
Even medians average their two middle values. Paired changes and pooled-median
ratios jointly bootstrap complete aligned 12-round blocks with 10,000 draws and
seed 20261018. All 763 comparisons are preserved. Builds, tests, profiling,
hashing, reports, archive work and Git do not overlap collection timers.

## Correctness and mechanism

The semantic ledger has 64 strict output/zero-leak configurations covering
native/LLVM, O0/O2, worker/arena configurations, joined coroutines, nil-list
creation, growth, integer widths, aliases, temporary owners and value expressions
that replace field/global/indexed owners. The permanent regression fixture also
checks a borrowed list parameter and positive narrow-integer literals. Native
code-generation probes show that eligible local and field appends each
lose one retain/release pair; effectful and ThreadSanitizer probes retain it.
Actual compression disassembly confirms its removal from the 65,535-token fill.

All 176 ordinary application cases, 88 byte-exact streaming/coroutine checks and
six corrupt-CRC rejections pass. Compressed bytes stay identical, with independent
system-gzip decoding. Gzip/tar, differential, raw-collection-slot and coroutine
borrow-path checks pass. A production compiler rebuilt after applying the change
passes the permanent native/LLVM O0/O2 test and gzip/tar suite, and its fresh
compression build repeats all 22 exact-output and independent-decoding checks.

One broader `field_compound` fixture is an inherited failure: production,
candidate and LLVM all exit at assertion 2 without output. Its logs and controls
are retained; it is not counted as a passing check or repaired in this change.

A preceding local-alias library experiment is left out: disassembly showed that
it still retained and released the token list on every append. It passed its
correctness checks, but was not timed and carries no speed claim. Its diagnostic
evidence explains why the compiler change was pursued.

`evidence.tar.gz` retains drivers, compiler/library sources, identities, build and
validation logs, status files, disassembly, raw data, reports and the retention
decision. Executables, caches and input/output copies are excluded. Run
`ruby audit.rb` here for portable checks of hashes, schedules, raw point estimates,
selection, separate-cohort assessment and correctness ledgers. It does not
recompute confidence intervals or execute absent programmes. The archive and
published files each have complete checksum indexes.
