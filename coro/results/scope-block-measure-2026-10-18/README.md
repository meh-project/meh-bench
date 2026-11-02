# Reject scope block reuse after paired measurements

The private candidate retains one empty tracking block in each cached scope
record. It is not integrated. The baseline contains the
[scope lifetime repair](../scope-pop-lifetime-2026-10-18/README.md); its source
differs from the committed repair only in a comment. The preceding
[prototype record](../scope-block-prototype-2026-10-18/README.md) retains the
algorithm, lifetime counterexample and allocation diagnostics.

Identical registered fanout, spawnwarm and numeric-leaf sources are built with
the same preserved native compiler, full static runtime/library, balanced
optimisation and NEON pipeline. Corresponding caller objects are byte-identical.
Only the private runtime variants differ. Dynamic worker settings are 1/2/4/10;
registered IDs and benchmark task counts are unchanged. Timing and peak RSS come
from the existing benchmark protocol. Profiling, leak reports and sanitizer
runs are separate from ordinary timings.

The eleven-pair pilot covers 32 workload/worker cells (704 executions), alternating
variant order each round. Seven cells receive fifteen-pair confirmations (210
executions). Four spawnwarm cells additionally receive fifteen-pair identical-file
controls for each executable (240 executions): both nominal labels run the same
baseline file or the same candidate file. All 1,154 ordinary executions validate
completion, empty stderr and the timing/RSS protocol; final program hashes match.

## Results

In the pilot, single-worker fanout median time falls by 12.7%, 10.0% and 11.0%
at 1K/10K/100K tasks. Numeric medians range from -0.8% to +1.5%, with 16 KiB
higher median RSS. Registered spawnwarm shows no consistent gain; its pilot
100K four/ten-worker medians rise by 10.6%/8.8%.

Confirmation medians and nearest-rank p95, in milliseconds; RSS medians in KiB:

Workload | Workers | Baseline median | Candidate median | Change | Baseline p95 | Candidate p95 | Baseline RSS | Candidate RSS
--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---:
spawnwarm 10K | 4 | 6.283 | 6.688 | +6.4% | 10.892 | 10.960 | 24,080 | 24,096
spawnwarm 10K | 10 | 11.775 | 13.841 | +17.5% | 15.565 | 15.682 | 24,192 | 24,208
spawnwarm 100K | 4 | 76.070 | 91.898 | +20.8% | 95.404 | 100.014 | 217,472 | 217,600
spawnwarm 100K | 10 | 129.554 | 142.412 | +9.9% | 184.732 | 148.579 | 217,584 | 217,664

For 100K spawnwarm, paired-ratio medians also regress by 18.5%/7.4% at four/ten
workers. Identical-file controls at that count have median gaps below 1% and
paired-ratio gaps below 2.6%. The 10K controls are noisy, including a 15.8%
median gap for the same baseline at four workers; do not interpret every short
cell as a stable effect. Pilot 100K fanout regressions at two/four workers do not
repeat in confirmation (-3.4%/-6.2% median changes). Full cohort distributions
include paired ratios, p95, median RSS and maximum RSS; raw samples retain bytes.
With 11 or 15 samples, nearest-rank p95 equals the observed maximum and is a
coarse tail estimate.

The earlier diagnostic removed 9,999 allocation/free pairs at 10K single-worker
spawnwarm, but that does not establish a throughput gain. No general memory
saving is established either. The confirmed 100K spawnwarm regressions reject
the policy despite the single-worker fanout gain. The precise cause remains
unattributed; no allocator, cache or scheduling explanation is asserted.

## Correctness and reproducibility

The private candidate passes 72 bounded native/LLVM coroutine fixture/worker
combinations. Extracted ownership checks cover cache overflow, 1,000 reuse
cycles, repeated drain and no-worker release, with all 132 raw objects released
once on each backend. These checks are retained as diagnostics; they do not
establish a full protection/bootstrap gate for the rejected candidate. Existing
32 zero-managed-leak build smokes and caller object equality are retained too.

`evidence.tar.gz` contains input/compiler/program hashes, exact private runtime
sources, drivers, build logs, smokes, ordinary samples/stdout/stderr, summaries
and candidate ownership/safety evidence. Binaries, object files, full libraries
and caches are omitted. Timings cover native Darwin/arm64 only; this experiment
does not add LLVM performance or Linux coverage. No versions, installed
toolchains, release artefacts or frozen bootstrap generations are changed.
