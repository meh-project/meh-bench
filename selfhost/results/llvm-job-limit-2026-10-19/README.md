# Bounded LLVM jobs independently of partition count

Experimental branch `codex/llvm-job-limit`, source commit `90d10bd9`, remains
separate from main. `MEH_LLVM_JOBS=4` limits simultaneously active `llvm-extract`
and LLVM code-generation commands while retaining ten bitcode partitions.
An unset variable preserves the existing launch policy. This is a memory/latency
trade-off, not a new default or a claimed LLVM optimisation.

## Controlled code-generation comparison

Fifteen alternating warm pairs reuse ten captured, hash-verified bitcode shards
and the exact producer command flags. Both settings use the same small direct
helper driver compiled from the candidate's production process helper. The
observations time only the LLVM code-generation batch, excluding frontend,
optimisation, extraction and linking. Initial observations remain separate;
filesystem caches are retained. Runs are serial, on the M1 Max, without affinity
pinning. An AC-power observation during the run does not prove invariant power
or thermal state throughout the cohort.

| Measurement | Default concurrency | Four active jobs |
| --- | ---: | ---: |
| Median LLVM code-generation batch | 12.68 s | 25.93 s |
| Minimum–maximum warm batch | 12.24–13.79 s | 25.56–26.26 s |
| Initial batch, excluded from medians | 13.43 s | 26.21 s |

Median paired increase is 104.44%, with a deterministic paired-bootstrap 95%
interval of 103.08–107.51%. Every observation produces the same ten object hashes.
This stage regression is not a percentage regression for the complete build.
The helper driver's time-l RSS is a timed-job reported maximum, not compiler
or process-tree RSS; it must not be substituted for the profiles below.

## Separate full-build memory observations

The same candidate compiles frozen main sources with generic CPU selection,
balanced policy and full static runtime/standard library. Both observations use
ten partitions. Phase tracing and nominal 50 ms process-tree sampling are enabled;
these diagnostic runs do not form a controlled throughput cohort. The default
run additionally captures fixed bitcode fixtures during code generation, so its
wall time includes that instrumentation overhead. Neither run overlaps another
compiler benchmark or test.

| Measurement | Default concurrency | Four active jobs |
| --- | ---: | ---: |
| Timed-job reported maximum RSS, time-l | 4,269,146,112 B | 4,269,146,112 B |
| Sampled process-tree peak RSS | 8,961,802,240 B | 6,495,846,400 B |
| Sampled compiler peak RSS | 4,038,836,224 B | 4,249,026,560 B |
| Peak sum of code-generation children | 6,085,804,032 B | 2,690,351,104 B |
| Maximum observed active llc count | 10 | 4 |
| Peak single llc RSS | 891,240,448 B | 889,061,376 B |
| Diagnostic whole-build wall time | 324.08 s | 333.15 s |

The sampled tree peak falls 27.5%, about 2.47 GB. At the default tree peak,
the parent contributes 2,875,998,208 B and llc children 6,085,804,032 B.
With four jobs, the tree peak moves to the single optimiser: parent
3,223,322,624 B plus opt 3,272,523,776 B. Independent component maxima are
not additive. Partition-extraction concurrency also falls from ten to four;
its child-memory peak falls from 3,074,129,920 B to 1,332,101,120 B.
The cap reduces concurrency rather than individual-worker memory.

Both complete outputs match after strict Mach-O UUID/signature normalisation:
`f3194ec795a7d5129090a2743e20c27bcb4528c8f884253979c3a9acdfe5555a`.
Raw identities are retained. These output compilers compile the frozen main
source, so they do not themselves contain the experimental job-limit option.

RSS sums can count shared pages repeatedly and snapshots can miss brief peaks.
They do not measure unique physical memory, live heap or allocation volume.
The 6.05 GiB sampled sum is not proof of fitting an 8 GiB Pi, nor an observation
from physical Cortex-A76 hardware. A four-core host ordinarily selects only
four partitions; reproducing this particular trade-off requires explicitly
retaining ten smaller partitions as well as limiting active jobs.

## Compiler cost and acceptance

The prototype remains experimental on `codex/llvm-job-limit`; no concurrency
default changes and no compiler source from this experiment is promoted here.
The explicit job cap offers a substantial sampled memory reduction with a clear
code-generation latency cost. The independent compiler-cost confirmation does
not reproduce the preliminary small regression, but does not prove zero cost.

Same-seed direct compiler size rises from 11,597,168 to 11,597,280 bytes (+112).
Loaded sections grow by 4,240 bytes, including 4,032 bytes of text and 208 bytes
of constant data; padding absorbs most of that in the file-size comparison.
The original unbounded helper remains the default path.

Both independent direct-build cohorts use the preserved producer binaries,
frozen main `68bb1195` input, generic CPU, balanced policy, neon pipeline and
full static runtime/standard library. Here default policy means the job-limit
variable is unset, not the default macOS linking policy. Tracing is disabled.
Each cohort uses a consistent output/cache pathname, with separate retained
builder cache contents; filesystem caches are not flushed. Cohorts are not pooled.

| Cohort | Warm pairs | Baseline median | Candidate median | Median paired change | Paired-bootstrap 95% interval |
| --- | ---: | ---: | ---: | ---: | ---: |
| Preliminary | 7 | 96.46 s | 96.69 s | +0.218% | +0.093% to +0.384% |
| Independent confirmation | 15 | 96.35 s | 96.26 s | -0.167% | -0.527% to +0.240% |

The suspected preliminary regression triggered fifteen fresh alternating pairs.
The confirmation includes the slow twelfth pair in both builders; no outliers
are removed. Initial observations are separate: 107.98/107.67 s for the first
cohort and 108.16/108.55 s for confirmation. Preliminary reported RSS medians
are 923,975,680/924,041,216 bytes; confirmation medians are
923,959,296/924,041,216 bytes. These are timed-job maxima, not live heap.
Every compiler output is 11,597,168 bytes and has strict normalised content hash
`e468f3feffb9426fff81bcf6998d59b4becc3bf8e4600f97f55be9773624734b`.
Those outputs compile main sources and do not contain the prototype option.
All source, producer, tool and runtime-object guards pass. Actual LLVM/Clang/LLD
binary identities were checked again after confirmation. Light isolated source
and test preparation occurred during the preliminary cohort; confirmation
restricted other work to brief read-only observation/evidence preparation.
Neither cohort overlapped other builds, compiled tests or benchmarks.

## Correctness gates

Focused process-helper tests pass through direct and LLVM backends: concurrency
bounds, out-of-order completion/refilling, unset/1/2/4/16 limits, malformed limits,
empty input, failed commands, missing executables, signals, progress and reaping.
Closure adapters, profiling callbacks and shared C ABI checks pass. Coroutine
calls, lexical scopes, stack growth and cancellation pass, including one/four
workers and debug/none/aggressive modes for growth. LLVM TSan controls pass.
TSan deliberately disables executable IR partitioning; its one clang IR command
follows the preserved unbounded path with JOBS=4. These controls establish
compatibility, not bounded multi-job sanitiser scheduling.

All thirteen workloads in three configurations (candidate LLVM, candidate direct,
predecessor direct) pass exact expected stdout, empty stderr and zero status.
[Individual workload observations](workload-diagnostics.tsv) retain executable,
text and total allocated-section sizes, phase observations and reported RSS.
Each fixture/backend uses a fresh dependency cache; direct entries include
building the static runtime. These one-off traced builds are diagnostic checks,
not a warm throughput cohort. Phase fields are not additive, allocated sections
include zero-fill, and these measurements are not programme RSS or heap volume.
Direct candidate/predecessor executable and text sizes agree for every workload;
whole-image identity is not asserted because cache-path strings differ.

Both gzip suites pass. Fresh static three-generation self-host verification
passes in 108/108/107 seconds. All three strict normalised stage hashes are
`ab6de554f7751bad6716c1918f74ddc2b2c52e047c2d73d1971d35ce05d7e73b`.
These gate timings are separate from the compiler-cost cohorts.

The archive retains two unsuccessful validation-driver attempts: an obsolete
backend selector in the new coroutine script, corrected before rerunning, and
a sandbox-denied host query in the workload harness, rerun with permission.
They do not represent hidden compiler failures. Original commands and logs remain.

## RSS attribution control

A separate four-second Bash-parent/Perl-child control confirms that `time -l`'s
reported maximum can come from a descendant: sampled parent 2,097,152 bytes,
sampled child 540,426,240 bytes and reported maximum 540,475,392 bytes.
The child retains a 256 MiB string; Perl temporaries increase RSS beyond that
payload. This checks attribution, not compiler or LLVM memory behaviour.
The 4,269,146,112-byte profile statistic is therefore a timed-job reported maximum,
not a proved compiler-only peak. Sampled PID-attributed compiler observations
remain valid. Earlier report labels are corrected without changing raw values.

## Evidence and next work

The evidence archive contains raw observations, separate cohort summaries,
source/compiler/tool hashes, exact flags, cache and CPU policy, process samples,
phase traces, semantic output, failed-attempt provenance and self-host checks.
Large compiler binaries, generated IR, objects and caches are excluded; their
recorded identities remain. The archive and this directory have separate
SHA-256 manifests. RSS control scripts and raw samples are included.

The original baseline and LLVM comparisons remain in the preceding reports.
Next test per-function decoded instruction reuse for exact assembly/object
identity before measuring its compilation cost. Continue local instruction
selection separately, with focused semantic gates and fresh static self-host
verification for every retained compiler step. No ARM64-module integration,
WASM, runtime ABI or public language changes are introduced by this experiment.
