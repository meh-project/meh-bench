# Complete compiler build costs

Compiler sources at `63791ace`, Apple M1 Max (10 cores, 32 GB), Darwin 25.6
arm64, Homebrew LLVM 23.1.3. One preserved NEON-built compiler executes all
three configurations. Its identity, compiler/standard-library source hashes,
tool environment, resource logs, build logs and validation logs are retained.

All commands build the complete `mehc` directory with the checkout standard
library, `-Obalanced --runtime full --static-runtime --static-stdlib --force`.
The direct configurations select `MEH_ARM64_PIPELINE=stack` or `neon`; LLVM
selects `MEH_BACKEND=llvm` with no machine-pipeline override. No unrelated
builds or performance measurements overlapped these runs. Each output compiler
successfully checked the numeric-map fixture outside the measured command.
The final source manifest matches the initial manifest. All 27 builds and
their output-compiler checks succeeded.

## Warm builds

Seven samples per configuration in rotating order, retaining dependency caches
and forcing each compiler target to rebuild. Column medians are independent:

| Output pipeline | Wall (s) | Wall range (s) | User CPU (s) | System CPU (s) | Peak RSS (MiB) | Executable (bytes) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stack | 149.23 | 148.03–152.35 | 144.86 | 4.18 | 871.7 | 11,549,456 |
| NEON/allocation | 169.35 | 167.32–177.15 | 164.81 | 4.34 | 872.1 | 11,599,136 |
| LLVM | 306.75 | 304.52–319.61 | 390.12 | 10.48 | 6,188.9 | 25,084,592 |

The allocation/NEON pipeline costs **13.5% more compilation wall time** than
stack (20.12 seconds), with nearly unchanged peak RSS and a 0.43% larger output.
It takes 55.2% of LLVM's wall time under these full-static build settings.
No sample was omitted. These are output-pipeline costs using one fixed builder;
they do not measure the execution speed of the resulting compiler binaries.
This aggregate observation does not isolate allocation from vectorisation.

[`samples.tsv`](samples.tsv) retains all cold, warm and traced observations;
[`medians.tsv`](medians.tsv) contains only the seven warm samples per pipeline.
Its columns are fixture, backend, samples, batch count, median wall/user/system
seconds, and median peak RSS bytes. Raw resource logs and output validations
are included for every observation. Warm caches permit runtime archive reuse;
they do not imply every dependency-analysis cache was already populated.

## Separate phase diagnostics

One additional traced build per pipeline, excluded from warm medians:

| Phase | Stack (s) | NEON/allocation (s) | LLVM (s) |
| --- | ---: | ---: | ---: |
| Reachability | 82.482 | 81.158 | — |
| Direct validation | 2.853 | 2.853 | — |
| Direct emission | 47.398 | 65.931 | — |
| Assembler | 7.014 | 7.351 | — |
| LLVM IR, inclusive | — | — | 157.111 |
| LLVM optimisation/partitioning | — | — | 124.444 |
| LLVM machine generation | — | — | 13.176 |

These are diagnostic phase durations, not repeated timing distributions. The
selected rows omit other work and need not sum to build wall time; inclusive
IR includes nested phases. See `trace-1-*.phases` and the original trace logs.
Direct emission grows by 18.533 seconds with the new passes in this diagnostic.
Reachability is a larger shared cost: the stack trace records 23 passes,
22,861 function scans and 4,135 conversion scans. Investigate repeated scanning
and emission costs before assuming generated instructions determine compiler
throughput. Preserve interface, destructor and global-initialiser reachability.

## Cold preparations

One observation per configuration, each starting with a separate empty cache:

| Output pipeline | Wall (s) | User CPU (s) | System CPU (s) | Peak RSS (MiB) | Executable (bytes) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Stack | 163.83 | 158.36 | 5.11 | 916.1 | 11,549,456 |
| NEON/allocation | 183.35 | 177.51 | 5.42 | 916.8 | 11,599,136 |
| LLVM | 322.35 | 404.29 | 13.19 | 5,645.6 | 25,084,592 |

The new direct passes add 11.9% wall time in this cold observation, with nearly
unchanged peak RSS and a 0.43% larger executable. These are descriptive single
samples, not confirmed medians or a comparison of generated-program speed.
The first build's timing parser initially failed after successful compilation
and validation; the unchanged raw resource log was parsed after correcting an
AWK reserved-variable name, and measurement resumed at the second build.

The native backend prepares a separate LLVM-built runtime archive. Its warm
runs can reuse the same archive across both direct selectors. LLVM includes
runtime IR in the compiler target and uses automatic sharding on this host;
its full-static build cost includes that different dependency strategy.
BSD `time -l` peak RSS is the resource-accounting maximum, rather than a sum of
simultaneous process memory. Wall and CPU columns are independent measurements.

The [runner](../../compare-codegen.sh) reproduces the collection protocol.
Complete build measurements are distinct from the earlier
[compiler check timings](../../../darwin-arm64/performance/results/neon-2026-10-17/README.md).
