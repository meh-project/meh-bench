# Early static-runtime lookup: deferred after cold regression

Candidate `7b888e72` on `experiment/arm64-runtime-input-cache` records static-runtime
dependency discovery before parsing/analysis, then reuses ordinary artefact
validation. **Not promoted:** seven warm pairs improve compilation, but fifteen
cold pairs confirm a smaller regression. This cold/warm trade-off leaves the
candidate deferred. Main keeps native-input validity fix
`8e1fcbf1` and ordinary runtime discovery.

## Implementation and correctness

One 186-line private module plus seven call-site lines; no public/runtime ABI,
Analyzer/Node/BuildOptions fields, instruction lowering or cache revision change.
Discovery binds source/flag lists to the published content key, watches directory
and negative import candidates, and refreshes bare-module resolution. Existing
locking, source/compiler/tool hashing, target checks and atomic restore remain.
Malformed/unreadable records, unsupported directives, module/build graphs,
embedded assets and dynamic libraries take the ordinary frontend. Failed builds
cannot seal discovery; damaged headers force regeneration.

The mutation table passes cold/warm, edit/add/remove, malformed/recovered metadata,
damaged header, invalid/restored assembly and earlier project-shadow add/remove.
Actual stdout and separate phase/IR checks prove warm runtime analysis is skipped.
A two-row `@use` guard proves an old record cannot become valid merely because an
unsupported full build publishes a new ordinary key. Existing runtime/pipeline
families pass concurrency, output reuse, policies, native invalidation, stack/NEON
archive sharing and invalid selectors. See [invalidation-results.tsv](invalidation-results.tsv).
Essential new cases must join those existing families before promotion.

## Seven complete compiler pairs

Immediate accepted baseline symbol producer: `d7eada70fb54a80d75abdc128dbedbcc8acef238fc959ee61ed9e7e956f1c45c`.
Candidate: `72e88991515cde5a8726921ddea7fa451c4fd4a56948b1b78b664770065774c9`.
Fixed main compiler/stdlib input, balanced generic/NEON, full-static output,
one worker/LLVM shard, independent role caches at one active pathname. OS caches
are not flushed. Original three pairs are preserved in the seven-pair extension.

| Pair | Baseline wall (s) | Candidate wall (s) | Saving |
| --- | ---: | ---: | ---: |
| 1 | 35.81 | 30.79 | 14.02% |
| 2 | 31.34 | 30.76 | 1.85% |
| 3 | 31.42 | 30.78 | 2.04% |
| 4 | 31.62 | 31.39 | 0.73% |
| 5 | 31.70 | 30.69 | 3.19% |
| 6 | 31.28 | 30.79 | 1.57% |
| 7 | 31.37 | 30.34 | 3.28% |

| Warm median | Baseline | Candidate |
| --- | ---: | ---: |
| Wall seconds | 31.42 | 30.78 |
| User seconds | 28.40 | 27.64 |
| System seconds | 2.94 | 2.99 |
| Job peak RSS bytes | 851,656,704 | 828,604,416 |
| Generated compiler bytes | 8,973,984 | 8,973,984 |

Median **paired** wall saving is 2.0369%, user saving 2.9474%; these differ from
ratios of role medians. Median RSS falls 23,052,288 bytes (2.71%). The first pair
has unusually high baseline wall time and lower baseline RSS: candidate RSS is
46,497,792 bytes higher there. Retain it; its cause is unestablished. All other
pairs show about 23 MB lower candidate RSS. Individual rows are in
[seven-samples.tsv](seven-samples.tsv) and [seven-paired.tsv](seven-paired.tsv).

## Fifteen-pair cold confirmation

Every role/run has fresh compiler-cache contents at the same pathname; OS caches
are not flushed. All 30 builds pass frontend, controlled whole-image equality,
runtime-object identity and closing source/tool/producer checks. Each pair's
cache payload is independently archived and verified before retirement.

| Cold metric | Baseline median | Candidate median | Median paired change | Bootstrap 95% interval |
| --- | ---: | ---: | ---: | ---: |
| Wall seconds | 42.79 | 43.11 | +1.2456% | +0.3272% to +2.5210% |
| User seconds | 38.67 | 38.86 | +0.7540% | +0.1289% to +1.4223% |
| System seconds | 3.49 | 3.66 | +5.3371% | +3.4667% to +7.9882% |
| Peak RSS bytes | 900,481,024 | 900,530,176 | +0.0036% | +0.0018% to +0.0055% |

Candidate wall time is higher in 12/15 pairs. The cold regression is smaller than
the initial single-pair +3.59 seconds, which remains in the seven-cohort raw data.
Role medians differ from paired statistics. Cold RSS is effectively unchanged;
the warm reduction does not carry over. Both outputs remain 8,973,984 bytes.
See [individual samples](cold-confirmation/samples.tsv),
[paired summary](cold-confirmation/paired-summary.tsv) and
[archive verification](cold-confirmation/verification.tsv). The unchanged seeded
statistics helper is hash-pinned in `cold-confirmation/statistics.sha256`.

The warm saving and approximately 22 MiB lower warm peak do not justify adding
193 lines of cache/discovery logic with a confirmed cold cost in this phase.
Preserve the branch and definitions, leave main unchanged, and select another
allocation target. No further cold tuning or broad promotion checks are planned.

All 16 builds pass frontend checks, controlled cross-role compiler identity,
per-role runtime-object repeatability and cross-role equality under the existing
wrapper-filename normaliser. Closing source/tool/producer hashes pass. The symbol
producer grows 17,696 bytes to 9,749,904 bytes; this compiler-local cost is separate
from fixed-source output size. Candidate three-generation static self-host and
remaining resource/promotion gates are intentionally not run after deferral.

## Separate cold CPU profile

Fresh native calibration and ten reader negative controls pass. The successful
recording has 6,839 root samples / 6.839 seconds running weight, with 0.003 seconds
unavailable. Discovery recording accounts for 104 ms inclusive (90 ms in cacheKey),
sealing 13 ms and all JSON.Marshal 16 ms. This small-fixture profile does not
attribute the full-build cold regression.

String search is a possible next allocation target: `indexOfSequence$string`
accounts for 2.781 seconds inclusive / 1.170 seconds self; child list release and
retain account for 868 / 569 ms. These overlapping cold LLVM-runtime-preparation
weights are not warm compiler speedups. A cheap impossible-match guard before
building the skip table is an unimplemented hypothesis. Preserve empty-pattern and
extreme-offset behaviour and measure direct/LLVM/runtime policy independently.
Tables are in [cold-profile/](cold-profile).

## Reproduction and retention

Use [the shared procedures](../../../../meh-docs/test-inventory.md) and
[self-build protocol](../../README.md). `definitions/` retains exact controllers,
patches and profiler readers; `source-definitions.tsv`, `sources.sha256`,
`producer.sha256` and `measurements.sha256` authenticate text inputs/results.
SHA256SUMS and the shared [archive inventory](../raw-archives.tsv) identify raw
payloads outside Git. Extraction receipts precede retirement of completed caches,
native recordings and duplicate calibration images. Working producers, warm role
caches and observations remain. Restore recorded paths before replay; the project
shadow fixture needs its recorded temporary lexical-root alias.

Failed preflights are retained in raw evidence: ambiguous unqualified JSON Parse,
a loader-rejected relative `@use`, a missing sparse fixture and a profiling fixture
with an unintended sibling C main. These were setup/prototype failures; none is
a passing control or a separate compiler fix. Only failed dependent work was rerun.

For future amd64, validated discovery reuse requires the same native-content,
negative-resolution, lock/publication and conservative-fallback proofs. No amd64
performance gain is established.
