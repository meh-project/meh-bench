# Static-runtime frontend ceiling and cache-input audit

This is a fixed-input diagnostic, **not a production cache implementation**.
Three alternating complete compiler pairs give a median paired wall saving of
3.823% and user-CPU saving of 3.330% when omitting the warm runtime dependency's
frontend and ordinary cache validation. Actual validated-cache savings will be
smaller. No compiler change is promoted, cache revision is unchanged (ARM64 23,
LLVM 2), and the installed/root compiler is untouched.

Both roles use the same symbol-preserving diagnostic producer:
`93cd8ffbdfee15875ab1c5c0f7757a71a6740673d7d87a64668763e20900308e`.
It is built from main `6ff1728b` plus the archived nine-line diagnostic patch.
The patch retains normal cold building and locking, but permits a controller-only
mode to return an existing archive without validation. It must never be promoted
as an optimisation. The frozen source/tool/producer inventories, identical complete
output assertions and runtime-object checks are what make this measurement useful.
They do not make the bypass correct for mutable user projects.

## Measurements

| Pair | Normal warm build (s) | Ceiling mode (s) | Wall saving |
| --- | ---: | ---: | ---: |
| 1 | 31.54 | 30.33 | 3.836% |
| 2 | 31.48 | 30.39 | 3.463% |
| 3 | 31.65 | 30.44 | 3.823% |

All six outputs are 8,957,472 bytes and repeat under the existing Mach-O
UUID/signature/exact runtime-wrapper cache-key normaliser. Both distinct paths
produce the same normalised image. Each output passes the existing frontend
control. Raw runtime objects repeat per role and agree across roles after only
the existing wrapper filename normalisation. The comparison derives from the
existing complete-build harness; no new permanent runner or language test is added.

Median warm kernel peak RSS from native time is 851,656,704 versus 828,456,960
bytes: 23,199,744 bytes (2.72%) lower. Cold observations, with the bypass disabled
for both roles, are 42.65/42.33 s and 900,431,872 bytes each; they are excluded.
The environment is Darwin/arm64, generic/neon, balanced, full static runtime and
stdlib, one worker/shard, with separate cold-then-warm role caches activated at
one consistent pathname. Individual rows, host, exact flags and source/tool/
producer hashes are committed. Inputs are initially authenticated and source/
producer identities close after every build; runtime objects are checked against
the cold originals after every warm build. This is a planning screen, not a
seven-pair promotion gate or a claim about unchanged programme runtime.

Separate profiling runs use the same native observer whose SHA matches the
previously calibrated fresh-concat controls. Output and runtime-object identities
close again. No profile timing is included in the benchmark cohort.

| Separate native profile | Normal | Ceiling |
| --- | ---: | ---: |
| Root kernel peak RSS (bytes) | 851,640,320 | 828,440,576 |
| Periodic maximum RSS (bytes) | 844,300,288 | 828,440,576 |
| Peak physical footprint (bytes) | 844,137,384 | 820,954,000 |
| Native sample count | 2,612 | 2,359 |
| Runtime source-load through analysis span (ms) | 754 | 0 |

Periodic root samples miss a transient in the normal run; the lifetime kernel
peak is separate. These measurements establish neither heap bytes saved nor a
process-tree saving. No new maximum-stack or programme-memory claim is made.
The existing compiler input and generated code are unchanged by the diagnostic
mode, so the thirteen programme suites and three-generation verification are not
repeated for this non-promotable ceiling measurement.

## Cache audit: confirmed missing direct native inputs

Before adding an earlier lookup, inspect the existing key. `buildItems` includes
workspace sources and loaded Meh dependencies, but not resolved assembly/C assets
outside the primary workspace. One consolidated temporary reproducer changes an
external function from returning 17 to returning 23, once with an ARM64 assembly
asset and once with an explicit C implementation. Each case uses an independent
cache, proves a cold result of 17, proves an unchanged cache hit, edits only the
asset, and rebuilds without force. The accepted predecessor compiler SHA begins
`8178c9c4` (full identities are in the recorded inputs).

Both cases reproduce the bug: the changed build reports `up to date (cached)` and
still prints **17 instead of 23**. Original stdout, expected values, build logs,
exact asset snapshots and closing input guards are committed under `cache-bug/`.
The baseline controller succeeds only after confirming both expected failures;
these are confirmed defects, not passing semantic tests. Reproduction and build
benchmarks run serially. No fix is claimed in this checkpoint.

First fix direct resolved asset membership in the ordinary artifact key. Fold
regressions into the existing transitive-cache family, using shared setup and
labelled table rows; do not add a standalone permanent runner. This finding says
nothing about complete transitive C preprocessor/header dependency coverage.

Then investigate a bounded early runtime lookup with exact dependency contents,
source-directory additions/deletions, target variants, changed assembly assets,
compiler/tool/flag identities, output/header validity, project import shadowing
and existing lock/atomic-publication fallbacks. A stored list of successful imports
alone is insufficient: a new earlier lookup candidate can change resolution.
Do not use archive existence or mtimes as the validity proof. Stop if this becomes
an unproductive broad cache redesign; the ceiling is useful evidence, not a
requirement to recover every measured microsecond.

The principle applies to future amd64 too: avoid rebuilding validated dependency
representations, while keeping resolution and native-input invalidation correct.
This is separate from instruction lowering and does not duplicate LLVM optimisers.
No amd64 performance result is established.

## Reproduction and retention

The large raw archive stays outside Git, indexed by the shared
[archive inventory](../raw-archives.tsv). `SHA256SUMS` authenticates it; the committed
payload list and extraction receipt identify every retained file. Verbatim original
drivers, fixture-generating commands and diagnostic patch are exported under
`definitions/`, with archive/entry/size/content hashes in `source-definitions.tsv`.
`measurements.sha256` identifies committed measurement tables. Restore the archive's
original workspace layout and its seed producer dependency before replaying drivers.
The seed is retained in earlier accepted/fresh-concat evidence, identified by SHA.

Full independent extraction checks PAX paths/links, every file size/SHA, hardlink
identities, complete inventory, gzip trailer and closing originals before retiring
only completed diagnostic caches and duplicate compiler outputs. The diagnostic
producer, source checkout, outputs in `screen/outputs`, raw observations and bug
reproductions remain. Restore receipt-listed paths before historical replay.

The archive controller's final console line retains an inherited 'policy cache'
label. Its actual six retired paths are listed explicitly in `retired-paths.txt`
and the archived controller; no policy-test payload or producer was removed.
