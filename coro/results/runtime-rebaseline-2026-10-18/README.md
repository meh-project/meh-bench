# Rebaseline registered coroutines and investigate work distribution

This record preserves completed measurements after the cached-FP integration,
without changing the production runtime. Darwin/arm64, Apple M1 Max; exact host,
source identities, compiler hashes, commands and validation logs are archived.
The preceding [compiler build-cost record](../../../selfhost/results/cached-fp-2026-10-18/README.md)
is already committed separately.

## Registered workloads

The existing registered `fanout` and `spawnwarm` inputs are unchanged. Both warm
the worker pool and use the existing benchmark publication override (threshold
256, compared with the runtime default 1024). These are registered workloads,
not ID-free detached or scoped substitutes. Dynamic workers are 1/2/4/10 and
task counts 1K/10K/100K. Eleven rounds rotate baseline/candidate/LLVM execution
order: 792 validated observations, separate from all profiling runs.

Baseline is the preserved-register forwarding compiler; candidate is the
repository-source three-generation cached-FP compiler. Sources, runtime, flags
and input paths are held fixed. Native caller objects are byte-identical for
both workloads; normalised baseline/candidate executables also match. Therefore
labelled timing differences do not demonstrate a compiler or scheduler change.
Some smaller configurations differ by more than 5%; these are unresolved timing
variation, not accepted transformations or proof of a regression. The earlier
[identical-file controls](../preserved-registers-2026-10-18/README.md) also showed
substantial variation. No runtime optimisation is accepted from these results.

At 100K tasks, candidate medians and process peak RSS are:

Workers | Fanout ms | Fanout KiB | Spawnwarm ms | Spawnwarm KiB
---: | ---: | ---: | ---: | ---:
1 | 20.878 | 16,832 | 80.459 | 217,328
2 | 32.008 | 17,632 | 70.503 | 217,568
4 | 67.122 | 17,552 | 95.866 | 217,520
10 | 102.330 | 19,504 | 134.080 | 217,600

See `registered/summary.tsv` for every variant, task count, median, p95, range
and median/maximum process RSS in KiB. Raw RSS remains in bytes in `samples.tsv`.
RSS covers the process, not just coroutine storage. Eleven-sample nearest-rank
p95 is the maximum; it is not a precise estimate of a population tail.
Eight separate 100K-task statistics runs are in the evidence archive. Existing
statistics do not explicitly count stack migrations or page-commit calls;
occupancy does not prove either count is zero.

## Work-distribution diagnostic

A private runtime copy exposes publication threshold and global take-batch
size as process settings, configured before workers are created. The patch is
in `routing/diagnostic-runtime.patch`; it is not applied to the repository.
The fixture retains the numeric kernels and adds an eight-entry buffered event
channel around four tasks. Events report worker identities and logical kernel
overlap. They do not establish simultaneous hardware execution.

Three rotating rounds cover two numeric families, 1/2/4/10 workers, cold/warmed
pools, share thresholds 1024/2 and take batches 256/1, on native and LLVM:
384 observations. Sixteen separate leak-enabled smokes pass. This modified
fixture is diagnostic, not an ordinary performance acceptance benchmark.

For the native ordered-FP family, four workers and a cold pool:

Share threshold | Take batch | Median ms | Median workers observed | Median RSS KiB
---: | ---: | ---: | ---: | ---:
1024 | 256 | 48.713 | 2 | 1,840
2 | 256 | 32.856 | 3 | 1,856
2 | 1 | 16.954 | 4 | 1,872

The warm-pool configured case uses one observed worker and takes 65.295 ms;
share 2/take 1 uses four and takes 17.030 ms. LLVM shows the same distribution
pattern (45.498 to 15.892 ms cold, 60.297 to 15.876 ms warm). This supports
investigating small ready queues and batch hoarding independently of codegen.
It does not justify globally changing thresholds: extra publication/take work
could hurt high task-count workloads. Full unchanged workload comparisons,
correctness tests and memory checks remain necessary before integration.
`routing/summary.tsv` includes all modes and memory costs. Its three-sample p95
is also the maximum and has little tail-estimation value.

## Lock diagnostic and limits

Six shared metadata lock kinds are instrumented in 16 separate runs, two
workloads, four worker counts and sample rates 128/1024. The four-thread native
probe verifies 40,000 acquisitions; disabled instrumentation emits no report.
All reports pass the existing parser, with no untracked hooks or clock errors.
The archived summary was independently regenerated from the raw reports.

For four-worker fanout at rate 128, the state lock records 200,004 acquisitions,
432,575 failed compare-and-swaps and 413,730,171 polls. Sampled mean wait/hold
are 1,691.04/174.57 ns. Spawnwarm records 300,105 state acquisitions and
151,163 failed compare-and-swaps. These identify contention worth investigating;
profiling perturbs scheduling and frames, so its elapsed times and RSS must not
be compared with ordinary runs. Native queue and object-local locks are outside
this probe's scope.

The helper uses `clock_gettime(CLOCK_MONOTONIC)`. The recorded nonzero durations
are quantised to 1,000 ns, including the accounting control. Zero sampled holds
therefore do not prove free locking; sub-microsecond estimates need a better
clock measurement before being used to choose a transformation. The clock
helper has not been changed in this phase.

## Evidence and verification

Each subdirectory contains `evidence.tar.gz`, preserving raw stdout/stderr,
source inputs, build logs and available hash/validation manifests. Registered
object disassembly is included; executable/object binaries, build caches and
full standard-library copies are omitted. Routing source plus its runtime patch
and guarded source identities preserve the diagnostic modification. Drivers
retain original absolute temporary paths as historical commands, not a portable
one-command rerun harness.

Before archiving, all 792 registered outputs were checked against the sample
rows, all 384 routing outputs were reparsed (including paired worker events),
and ordinary stderr was checked empty. All 16 raw lock reports reproduce the
summary. Available source, builder and executable hashes and byte-equal native
caller objects were rechecked. This archival phase runs no new compiler/runtime
functional suites and claims no extension of Linux coverage.

Regenerate the KiB summaries from this directory with:

```sh
ruby summarise.rb .
```

`SHA256SUMS` covers the published files. Archive members can be inspected with
`tar -tzf registered/evidence.tar.gz` and corresponding routing/locks paths.
