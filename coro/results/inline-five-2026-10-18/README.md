# Five inline coroutine arguments

**Retained:** Darwin/arm64 registered direct calls with exactly five raw,
cleanup-free, single-word parameters now avoid the heap argument pack. Integer,
boolean, widened scalar float, channel and synchronisation parameters retain
their existing Meh argument classification. Managed, aggregate, indirect and
discarded/scoped calls retain their existing paths. Registered IDs, explicit
detach calls and the fanout/spawnwarm benchmark sources are unchanged.

The descriptor remains 200 bytes. The first four words use offsets 112–143;
the fifth temporarily borrows the embedded channel waiter at offset 72. The
entry wrapper loads that word from `argv - 40`, clears it and tail-branches to
the callee. It creates no frame or suspension point. Waiter registration
initialises its storage before publication, and never-started cancellation
skips park-metadata interpretation. Destruction/cleanup ownership is unchanged.
The original lifecycle-lock/publication order is retained.

The wrapper leaves reserved `x18`, stack-limit `x28` and frame-chain `x29`
untouched. Its existing tail-wrapper convention is consistent with
[Apple's frame-chain requirements](https://developer.apple.com/documentation/xcode/writing-arm64-code-for-apple-platforms).
Scalar float32 values retain Meh's widened eight-byte transport; this is the
existing Meh convention, independent of C float classification.

## Current-source confirmation

Compiler build costs are recorded separately in the
[self-build comparison](../../../selfhost/README.md): the preceding compiler
optimisations reduced matched full-build medians from 166.88 to 103.92 seconds
across seven warm pairs. That comparison predates this coroutine change; the
installation and fixpoint builds below are correctness evidence, not additional
ordinary build-time measurements.

Apple M1 Max / Darwin 25.6 arm64, LLVM 23.1.3, balanced NEON, full static runtime
and standard library. One compiler from the newly built isolated SDK builds
both variants from identical workload files. Baseline uses the original runtime
source with packed calls; candidate uses the new runtime entry and inline calls.
One fixed private stdlib/cache path is used while preparing the variants.
Fanout caller objects match byte for byte. Ordinary timing runs do not overlap
agent builds, profiling or diagnostic counters.

Fifty-one alternating native pairs per cell, dynamic workers and unchanged
100,000-task workloads. Times are medians in milliseconds:

| Workers | Spawnwarm packed | Spawnwarm inline | Wall reduction | Peak RSS packed / inline (bytes) | Fanout packed / inline |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 76.015 | 73.733 | 3.0% | 228,982,784 / 222,560,256 | 19.825 / 19.827 |
| 2 | 60.090 | 55.909 | 7.0% | 229,195,776 / 222,789,632 | 24.956 / 25.447 |
| 4 | 56.392 | 53.174 | 5.7% | 229,490,688 / 222,806,016 | 28.482 / 28.393 |
| 10 | 131.433 | 125.767 | 4.3% | 229,523,456 / 222,969,856 | 103.229 / 102.993 |

Spawnwarm peak RSS falls by roughly 6.4–6.7 MB at 100K tasks and roughly
0.6 MB at 10K. All packs remain live behind the benchmark's start gate, making
this allocation saving visible. Fanout uses fewer arguments and its medians
are effectively flat; its peak-memory samples still vary with scheduling.
At 10K tasks, spawnwarm median reductions are 4.0%, 6.7% and 4.3% at 1/2/4
workers; ten workers are effectively flat (+0.6%). No median regression exceeds
5% in the current-source 51-pair set.

The complete distributions, p95, maxima and peak RSS are retained in
[`native-long/samples.tsv`](native-long/samples.tsv) and
[`native-long/summary.tsv`](native-long/summary.tsv). Nearest-rank p95 is sample
49 of 51. The four-worker 10K spawnwarm p95 increased from 10.098 to 10.676 ms
in this set (+5.7%), while the preceding fifteen-pair check improved it.
A targeted **101-pair** check of the same binaries then measured median
5.304 / 5.078 ms and p95 **7.615 / 6.437 ms**, resolving the apparent tail
regression without excluding any samples. Its p95 is sample 96 of 101; see
[`tail-confirmation/`](tail-confirmation/).

## Earlier observations and LLVM references

Every phase retains its full sample table and identities:

| Directory | Collection | Variant meanings |
| --- | --- | --- |
| `initial` | 11 native pairs, 352 executions | `baseline` packed, `final` inline; same runtime archive including the unused new entry in both |
| `original-runtime` | 15 native pairs plus interleaved LLVM, 720 executions | Original runtime baseline, basic inline candidate, LLVM reference |
| `native-recheck` | 15 native pairs, 480 executions | Same exact native binaries as `original-runtime` |
| `publication` | 15 three-way rounds, 720 executions | Original `baseline`, basic inline `inside`, guarded unlocked-publication `final` |
| `long-confirmation` | 51 three-way rounds, 2,448 executions | Same binaries/labels as `publication` |
| `current` | 11 native pairs plus interleaved LLVM, 528 executions | Newly built current-source compiler; original runtime `baseline`, retained inline `final`, `llvm` reference |
| `current-confirmation` | 15 native pairs, 480 executions | Same exact binaries as `current` |
| `native-long` | 51 native pairs, 1,632 executions | Same exact binaries as `current` |
| `tail-confirmation` | 101 native pairs, 202 executions | Targeted four-worker spawnwarm 10K, same binaries |

All **7,562 ordinary executions** validated task counts, zero exit and empty
stderr. LLVM's position rotates among the native pair; native pair order
alternates. Eleven/fifteen-sample nearest-rank p95 is the observed maximum.
No timings were discarded, including initial regressions.

The initial original-runtime confirmation showed a 6.6% four-worker spawnwarm
100K regression and an 8.8% ten-worker 10K regression. A same-binary native
recheck did not repeat them. The current-source three-way collection also had
an unusually slow four-worker period: both fanout controls were around 77 ms
at 100K, compared with around 28 ms in subsequent checks. Its small spawnwarm
cell was slower by 16.4%; the fifteen-pair native check and 51-pair collection
did not repeat that regression. A separate process snapshot observed unrelated
desktop CPU activity; it does not establish the cause of individual timings.
Preserve these noisy observations when comparing future changes.

Current-source eleven-round interleaved LLVM comparisons at 100K tasks:

| Workers | Spawnwarm packed / inline / LLVM (ms) | Fanout packed / inline / LLVM (ms) |
| --- | ---: | ---: |
| 1 | 82.052 / 79.673 / 76.901 | 21.346 / 21.411 / 19.861 |
| 2 | 63.650 / 64.621 / 67.063 | 25.647 / 26.503 / 26.391 |
| 4 | 94.416 / 88.842 / 92.473 | 77.627 / 76.984 / 73.026 |
| 10 | 132.574 / 127.812 / 137.537 | 103.395 / 103.833 / 99.680 |

These describe that collection's conditions, including the slow four-worker
period. The later native-only timings are separate observations. No universal
LLVM parity or broad scheduler/fanout speedup is claimed.

## Rejected publication addition

The guarded alternative released the lifecycle lock before queue publication
only for untraced five-word spawns. Traced spawns retained locked publication:
trace decisions update the same flags word as cancellation, as documented in
the [earlier publication audit](../publication-2026-10-17/README.md).
It passed focused, traced and sanitiser checks, with identical caller objects
to the basic inline version. However, its extra median gain was small/mixed,
and its 51-round four-worker fanout 10K p95 rose from 3.746 to 7.314 ms.
That addition is **not retained**. The production change keeps the original
lock and publication order for every registered spawn.

## Correctness and bootstrap evidence

- The current-source regression test passed 69 runs across native packed,
  native inline and LLVM: sixteen mixed GPR/SIMD parameter patterns, narrow and
  unsigned boundaries, managed fallback/destruction, pre-start/parked
  cancellation, descriptor reuse, channel/select parking, FP edges, tracing and
  nested spawns with default/private/1,280-byte arena configurations. All leak
  reports were zero. Object checks verify raw5 calls, negative-offset GPR/SIMD
  loads, clearing, managed fallback and selector cache invalidation.
- Sixteen current-source ASan/TSan runs covered ordinary/traced cases at one
  and four workers without diagnostics. Separate earlier prototype and
  publication-variant runs remain in temporary workspaces.
- None/size/debug policies passed nested-spawn checks with undersized arenas
  and zero leaks. Invalid comparison selectors are rejected by direct codegen
  and ignored by LLVM. Existing runtime-cache and LLDB/debug suites passed,
  including imported-file backtraces and warm-cache dSYM regeneration.
- The isolated installation built the compiler, mehshape, meh-tools and both
  shared libraries. Doctor passed; the runtime exports `mehfn.spawnRaw5`.
  Nine default shared-runtime fixture executions and three executions compiled
  with the original packed-calling compiler passed with zero leaks.
- The preserved frozen compiler built the current compiler. Frozen source
  copies matched the repository and their hashes remained unchanged. Two
  further native generations reached the existing Mach-O-normalised fixpoint;
  second/third hashes match under [`fixpoint/`](fixpoint/).

The FP edge fixture exposed a pre-existing duplicate C `sqrt` declaration in
LLVM output. `babfcc5c` fixes identical extern declaration emission; the original
failure was retained. Its new regression test and three existing C/shared ABI
suites passed, and the repaired compiler completed the FP differential checks.

Source/compiler/program hashes, preparations, runners and validation logs are
retained alongside the tables. Diagnostic statistics are separate from
ordinary timings. No user installation, version, tag, release artefact, frozen
snapshot or native context ABI was changed. Linux execution was unavailable
for this new runtime entry; the previously verified Linux baseline remains a
separate result.
