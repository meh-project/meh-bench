# Initialise compression scratch buffers once

Constructing `DeflateScratch` already calls its zero-argument `init` method.
Three encoder paths immediately called it again, allocating and filling the
65,535-slot token buffer and Huffman work arrays twice. Commit `ddf304be` removes
those three calls; [candidate.patch](candidate.patch) records the entire change.
The compiler, match policy, buffer capacities and compressed bytes are unchanged.

All 22 compression inputs improve under both confidence-interval estimates.
Paired elapsed-time reductions range from 1.7% to 36.2%. No positive primary or
cross-role point estimate selects a longer follow-up. Whole-process peak RSS
medians fall 16–32 KiB on every input; these observations are not heap guarantees.

| Input | Baseline median | Candidate median | Paired change, 95% interval |
| --- | ---: | ---: | ---: |
| mixed | 42.0000 ms | 41.0320 ms | −2.3176% [−2.3568, −2.2496] |
| random | 30.6230 ms | 29.6640 ms | −3.1864% [−3.2337, −3.0446] |
| source | 55.7100 ms | 54.7525 ms | −1.7269% [−1.7539, −1.7087] |
| cp.html | 3.6370 ms | 2.6850 ms | −26.0995% [−26.2386, −25.9364] |
| fields.c | 2.9540 ms | 2.0045 ms | −32.1120% [−32.1796, −32.0047] |
| grammar.lsp | 2.6120 ms | 1.6650 ms | −36.2342% [−36.4223, −36.0951] |
| ptt5 | 15.1410 ms | 14.1830 ms | −6.3409% [−6.4001, −6.2605] |
| sum | 4.7720 ms | 3.8205 ms | −19.9517% [−19.9832, −19.8883] |

[primary-summary.tsv](primary-summary.tsv) retains both interval estimates,
absolute RSS and all 22 results. This is a matched before/after comparison of
the scratch change, rather than a comparison with the separate Go/zlib cohorts.

## Controlled measurement

Both variants use the production compiler SHA-256
`bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`,
NEON, `-O2` and full static runtime/stdlib linkage on an Apple M1 Max.
The library baseline is `327e68fa` (gzip source `feeb1317`); the candidate
differs only by the three deleted calls and matches the retained source.
Neither private variable-offset compiler experiment is used.

Builds reuse the same neutral staging, cache and output paths across variants;
copied executables are not re-signed. Compression executables are both 340,016
bytes. Memory decoding, ordinary streaming and joined coroutine streaming
pairs are byte-identical entire executables, so they serve as correctness and
identity controls rather than timing cohorts.

Each input has 84 measured rounds after 12 warmup rounds, with two roles per
physical executable. The 12-round schedule balances positions and all directed
role predecessors. There are 7,392 measured calls and 1,056 warmup calls.
Even medians average the two middle values. Both paired percentage changes and
pooled-median ratios jointly bootstrap complete aligned 12-round blocks, using
10,000 draws and seed 20261018. All seven comparisons, including within-programme
role calibrations, appear in [all-comparisons.tsv](all-comparisons.tsv).
All 110 eligible primary/cross-role comparisons have nonpositive point estimates;
[followup-selection.json](followup-selection.json) is empty.

Builds, correctness checks and profiling finish before collection. Reports,
hashing, archive work and Git follow collection. No competing benchmark jobs
are observed. Every timed call checks compressed bytes against the baseline;
input reads and output writes fall outside the encoder timer. RSS covers the
whole process. Source, input and programme guards pass throughout.

## Correctness and diagnosis

Both native/LLVM differential and gzip/tar suites pass with zero leaks. All
176 matched application checks pass across 22 inputs and four modes; all six
decoder applications reject a corrupt CRC trailer. Compressed output is identical
between variants and independently decoded by system gzip. A fresh production
build after applying the patch repeats all 22 exact compression checks against
the frozen baseline, with independent decoding and zero leaks, and passes the
gzip/tar suite again.

Separate bounded profiles locate the duplicate initialisation, and disassembly
shows two calls to the same initialiser in `dfdeflateBlocks`. The redundant call
accounts for about 32% of samples inside compression on fields.c and 6% on ptt5.
These profiles motivate the change; the controlled cohorts establish its gain.

`evidence.tar.gz` contains the profile/disassembly, build and validation drivers,
source snapshots, identities, logs, status files, raw samples and reports.
Executables, caches and input/output copies are excluded. The archive records
the harmless preparation adjustment needed to edit a copied read-only driver;
it precedes all application runs.

Run `ruby audit.rb` here to check published/archive hashes, schedules, identities,
sample counts, point estimates, follow-up selection, decoder controls and the
final exact-output ledger. The audit does not recompute confidence intervals or
run absent applications. `SHA256SUMS` seals published files, and the archive has
its own complete checksum and provenance indexes.
