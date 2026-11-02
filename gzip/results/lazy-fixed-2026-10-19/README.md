# Build streaming fixed Huffman tables on demand

`GzipInflateState` now builds its fixed literal and distance tables when it first
encounters a fixed block, then reuses them for that member. Stored and dynamic
blocks avoid that setup. Resetting the reader clears both cached and active
trees. The production change and mixed-block/reset regression test are committed
as `feeb1317`; [candidate.patch](candidate.patch) records the library change.

The 22-input assessment supports retaining this change. Ordinary streaming has
paired elapsed-time reductions of 0.8–31.6%, and joined single-worker coroutine
streaming has reductions of 0.7–28.1%. All 44 paired confidence intervals lie
below zero. Both interval estimates support gains in 43 cases; one coroutine
pooled-median-ratio interval crosses zero. No positive primary or cross-role
point estimate selects a longer follow-up. These observations do not establish
a speed gain for every possible fixed-block workload.

| Input/mode | Baseline median | Candidate median | Paired change, 95% interval |
| --- | ---: | ---: | ---: |
| mixed, streaming (quiet repeat) | 4.1370 ms | 4.0540 ms | −1.6644% [−1.9830, −1.3125] |
| grammar, streaming | 0.2635 ms | 0.1810 ms | −31.5628% [−32.2222, −31.0634] |
| mixed, coroutine | 4.3825 ms | 4.3225 ms | −1.4114% [−1.7021, −0.4908] |
| grammar, coroutine | 0.2955 ms | 0.2120 ms | −28.1244% [−28.9114, −27.1163] |

[primary-summary.tsv](primary-summary.tsv) contains the assessment's 44 rows,
including both interval estimates and absolute process peak RSS. Ordinary
streaming RSS is unchanged or 16 KiB lower; coroutine RSS is 16–32 KiB lower.
These are process observations, not general heap guarantees. Streaming executable
size changes from 320,288 to 336,960 bytes; coroutine size changes from 623,136 to
623,312 bytes. Memory-decoding and compression pairs are byte-identical entire
executables, so they are correctness/identity controls rather than timing cohorts.

## Measurement and overlap

All applications use one pinned compiler (SHA-256
`bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`), NEON,
`-O2`, full static runtime/stdlib linkage, and the same neutral cache, staged
library and output paths across variants. The baseline is `329dcf41`; the
candidate differs only in `gzip/incremental.meh`. The source at `feeb1317` matches
the measured candidate. Corpus identities and programme sizes/hashes are retained.

Each cohort has 84 measured rounds after 12 warmup rounds. Four roles use two
roles per physical executable. The 12-round schedule balances positions and all
directed role predecessors. Even medians average the two middle values. Paired
changes and pooled-median ratios jointly bootstrap complete aligned 12-round
blocks, using 10,000 draws and seed 20261018. All seven comparisons, including
within-executable role calibrations, are retained.

The original 44 cohorts overlap another session's build or validation in five
ordinary-streaming cases: mixed, random, source, periodic-5 and periodic-7.
[overlap.tsv](overlap.tsv) records the filesystem timestamp evidence. Those five
are repeated with unchanged programmes/inputs after other jobs stop. All five
quiet repeats confirm gains under both interval estimates. The assessment uses
those repeats separately; it does not pool them with the original observations.
The archive preserves every original sample/report. Both collections select zero
420-round follow-ups under the predeclared positive-primary/cross-role-point rule.
There are 16,464 measured calls and 2,352 warmup calls across the 49 cohorts.

## Correctness and audit

All 136 byte-exact checks pass across native/LLVM and ordinary/coroutine streaming
with zero leaks: 22 corpus inputs, nine stored/fixed/dynamic/boundary/member cases
and three independently zlib-validated mixed-block cases. The permanent test adds
fixed/dynamic/stored switches, late first use of fixed tables, fragmented reads
and reuse after resetting the same inflater; native and LLVM pass with zero leaks.
The gzip/tar and differential suites pass, including native/LLVM helper coverage.
All eight matched applications pass 176 validation executions with zero leaks;
all six decoders reject a corrupt CRC trailer. Compression output is checked
against system gzip, and memory output against source hashes. Streaming timers
check decoded counts and normal trailer completion; separate checkers verify bytes.

`evidence.tar.gz` retains drivers, fixtures, source/identity ledgers, logs, status
files, original and repeated samples, reports and selection records. Executables,
caches and corpus/output copies are excluded. An early validation launch preceded
the completed programme manifest and failed without executing an application;
its error and the successful subsequent run are both preserved.

Run `ruby audit.rb` beside this file for portable archive/hash, schedule,
predecessor, count, point-estimate, selection and assessment-summary checks.
It does not recompute confidence intervals, run applications or revalidate absent
binaries. `SHA256SUMS` seals the published files; the archive has its own complete
content manifest. No installed toolchain, version or tag is changed. Linux
execution and compiler build-time effects are not measured here.
