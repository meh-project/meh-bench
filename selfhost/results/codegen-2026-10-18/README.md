# Complete compiler build costs, 18 October 2026

One preserved compiler builds identical compiler and standard-library inputs
through three output pipelines on Apple M1 Max, Darwin 25.6 arm64, macOS 26.7.1,
with Homebrew LLVM 23.1.3. The builder reports `v0.73.2-dirty`; its SHA-256 is
`3e73c154cc1fb9a4d69171e4b93703801ac0dd49a441ff588e8f86ded0a29558`.
The input is `4333d048` plus the pending preserved-register forwarding
[source patch](source.patch). Before/after source manifests match. This records
pipeline compilation costs, rather than acceptance of that experiment or a
comparison of old/new builder execution speed.

All commands build `mehc` with the checkout standard library and
`-Obalanced --runtime full --static-runtime --static-stdlib --force`.
Native selectors are `stack` (`stack-v6`) and `neon` (`neon-v3`); LLVM uses
`MEH_BACKEND=llvm`. Each output compiler checks the numeric-map fixture outside
the timed command. All **30 builds and checks passed**, including three cold
preparations, three preparations at the actual warm cache paths, 21 ordinary
warm builds and three separately instrumented builds. No other builds or
performance runs were started by this workflow during the collection.

## Ordinary warm builds

Seven samples per pipeline run in rotating order. Each target rebuilds while
retaining its dependency cache. Column medians are independent; peak RSS means
the median of per-command resource-accounting peaks, in KiB (1,024 bytes).

| Output pipeline | Wall (s) | Wall range (s) | User CPU (s) | System CPU (s) | Peak RSS (KiB) | Executable (bytes) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stack | 86.98 | 85.51–89.61 | 82.42 | 4.59 | 895,712 | 11,566,304 |
| Allocation/NEON | 108.40 | 105.55–110.35 | 103.57 | 5.01 | 896,240 | 11,599,488 |
| LLVM | 317.20 | 304.94–342.41 | 400.98 | 12.96 | 6,349,072 | 25,117,728 |

Allocation/NEON adds **24.6%** wall time over stack (21.42 seconds), 528 KiB
median peak RSS and 33,184 output bytes. It uses 34.2% of LLVM's wall time under
these settings. This does not isolate allocation from vectorisation or measure
the execution speed of the generated compilers. The native backend's cached
runtime archive and LLVM's normal runtime-IR treatment remain part of their
respective build strategies; identical flags do not imply identical work.

All samples are retained in [samples.tsv](samples.tsv). [medians.tsv](medians.tsv)
uses only the seven `warm` rows per pipeline; its last column remains raw RSS
bytes. Cold, `prepare` and `trace` rows are excluded. The raw resource logs
include wall, CPU, memory and other accounting; peak RSS is not a sum of
simultaneous process peaks. Output size is constant within each pipeline.

The runner now explicitly prepares each selector at its actual warm cache path.
Stack and allocation/NEON share a path, while pipeline-specific keys can select
separate dependency archives. The older [17 October record](../codegen-2026-10-17/README.md)
has different input sources, builder and preparation protocol; its 13.5%
pipeline overhead is historical evidence, not a controlled before/after
comparison with this collection.

## Separate phase diagnostics

One additional instrumented build per pipeline, excluded from ordinary medians:

| Target phase | Stack (s) | Allocation/NEON (s) | LLVM (s) |
| --- | ---: | ---: | ---: |
| Reachability | 18.470 | 18.786 | — |
| Direct validation | 2.896 | 2.877 | — |
| Direct emission | 48.521 | 68.387 | — |
| Assembler | 7.161 | 7.583 | — |
| LLVM IR, inclusive | — | — | 164.407 |
| LLVM optimisation/partitioning | — | — | 133.659 |
| LLVM machine generation | — | — | 12.983 |

All three traces have paired events and no failed phases. Selected phases omit
other work and need not sum to wall time; inclusive IR contains nested phases.
The summaries preserve exclusive/inclusive distinctions and unattributed gaps.
Direct emission accounts for most of the native pipeline difference in these
single diagnostics (19.866 seconds), but its timer covers several passes.
Do not attribute that difference to one pass without further profiling.

## Reproduction and provenance

The [current runner](../../compare-codegen.sh) accepts a preserved builder,
a new output directory and a sample count. `runner.sh` is a reference copy of
the exact script used here, retained at a different directory depth. Builder,
output and source hashes, version/host/tool metadata, all build and validation
logs, raw resource logs and phase summaries accompany this record. The original
binaries and caches remain outside Git under
`/tmp/meh-codegen-overhaul/preserved-carriers/compiler-codegen-2026-10-18`.

Single cold and cache-path preparation observations are preserved, without
claiming cold-start distributions. This full-build collection does not extend
ABI, sanitiser, Linux execution or multi-generation fixpoint coverage. Those
checks and any numerical-kernel gains require their own evidence.
