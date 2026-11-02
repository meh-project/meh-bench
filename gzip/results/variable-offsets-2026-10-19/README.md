# Reject the first variable-offset raw-access lowering

This private compiler candidate emits unshifted `[x9, x10]` addressing for integer
local byte offsets. Stores additionally require a literal or integer-local value.
Constant offsets, complex/global expressions and TSAN retain their existing paths.
It is **not retained**: small repeatable compression losses fail the repository's
same-input Go/zlib exception. Production compiler sources remain unchanged.

The [candidate patch](candidate.patch) passes semantic tests and a native
three-generation compiler fixpoint. An isolated roundtrip shrinks from 26 to
20 instructions. These code-size results do not establish an application win.
Baseline compiler SHA-256 is
`bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`;
candidate SHA-256 is
`93be2cc18aa3a39b4dd664876716bade741cec6ab3c36ef0837975f525ead51f`.

## Controlled results

The 22-input/four-mode confirmation has 88 cohorts, 84 balanced four-role rounds
each, and 12 warmup rounds. Two roles share each physical executable. Builds use
identical neutral cache/output paths, full static runtime/stdlib, NEON and `-O2`.
Library/fixtures are held at the recorded f217 endpoint. All seven primary,
cross-role and role-calibration comparisons are retained, with standard even
medians and joint complete-12-round-block bootstrap intervals (10,000 draws,
seed 20261018).

Thirteen cohorts have a positive primary/cross-role point and select 420-round
follow-ups. Another three compression cohorts overlap later verification builds;
they are independently repeated at 420 rounds. All originals are preserved.
The 16 follow-ups run serially after other sessions stop. The assessment uses
each follow-up separately, without pooling it with its original observations.
There are 56,448 measured calls and 4,992 warmup calls across both collections.

[primary-summary.tsv](primary-summary.tsv) retains all 88 assessment rows. Paired
intervals support gains on 20 memory, 21 ordinary-streaming, 21 coroutine-streaming
and 15 compression inputs. Four compression paired intervals indicate losses;
three also have positive pooled-median-ratio intervals:

| Compression input | Paired change, 95% interval | Pooled-median ratio change, 95% interval |
| --- | ---: | ---: |
| `cp.html` | +0.2420% [+0.0814, +0.3719] | +0.2973% [+0.1622, +0.4189] |
| `fields.c` | +0.2232% [+0.0846, +0.4232] | +0.1651% [0.0000, +0.3473] |
| `ptt5` | +0.2277% [+0.1761, +0.2833] | +0.2245% [+0.1138, +0.3157] |
| `sum` | +0.2217% [+0.0934, +0.4217] | +0.2574% [+0.1234, +0.4920] |

## Same-input competitor check

A fresh check uses the candidate compiler with retained gzip `feeb1317`, Go's
default compression and zlib level 6. Input bytes are identical across encoders.
Output allocation and codec setup are inside compression timing; input loading
and output-file writes are outside. These are default implementations, not
equivalent algorithmic effort. Sizes and whole-process peak RSS remain in the
tables. All 22 common inputs and all nine encoder/decoder combinations pass
correctness before timing. Loaded zlib version is checked in every call.

Four affected inputs receive one warmup cycle and 13 measured six-order cycles:
78 samples per implementation/input, 936 measured calls and 72 warmups. Position
and cyclic predecessor frequencies are balanced. The gate fails on all four:

| Input | Median paired Meh/Go time ratio | Meh/zlib time ratio |
| --- | ---: | ---: |
| `cp.html` | 12.478 | 7.949 |
| `fields.c` | 17.560 | 12.954 |
| `ptt5` | 6.248 | 2.097 |
| `sum` | 10.482 | 3.365 |

Every observed Meh time exceeds every reference time for the same input. The
[sample-range proof](regression-gate-bound-proof.tsv) therefore bounds every
possible joint-cycle-resampled median ratio above one: no bootstrap draw can
satisfy the declared requirement for an upper 95% bound below one. Additional
bootstrap draws are unnecessary for rejection.

These four selected Canterbury cases are not a full-corpus competitor summary.
Their large Go/zlib gaps already appear in the preceding hash-load comparison;
fresh Meh medians are about 1–2.4% lower than that historical cohort. Separate
cohorts do not establish a causal optimisation gain. The controlled compiler
regressions above remain the reason this candidate is rejected.

## Evidence

`evidence.tar.gz` includes the final confirmation, all follow-ups, overlap and
selection records, semantic/fixpoint proofs, source patch, build/identity ledgers,
reference fixtures, correctness records and focused competitor samples/logs.
Earlier experimental generations remain separate in the private experiment;
they are not pooled into these results. Executables, caches and input/output
copies are excluded. `SHA256SUMS` and the archive's content manifest seal the
record. Binary identities and confidence intervals are recorded evidence.
No installed compiler, version or tag changes. A tighter private variant is a
separate experiment and has no accepted performance result in this record.
