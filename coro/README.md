# Coroutine shootout: Meh vs Go

Separates coroutine pool start-up, pool wake-up, controlled task lifecycle,
local descriptor bursts and scheduler scaling. Comparative workloads exist in
both languages with equivalent completion semantics.

## Workloads

| Workload   | What it measures                                   | Size                        |
|------------|----------------------------------------------------|-----------------------------|
| `spawnwarm` | Warm, globally published barrier lifecycle       | 100,000                     |
| `fanout`   | Recursively published scheduler scaling           | 100,000                     |
| `mass`     | Concurrent blocked coroutines (per-coroutine cost) | 100,000 held, then released |
| `pingpong` | Rendezvous handoffs through a 1-slot channel       | 1,000,000 messages          |
| `select`   | `select` between two channels                      | 500,000 selects             |
| `depth`    | Deep post-order recursion (on-demand stack growth) | 4,000 frames                |
| `spawnburst` | Historical buffered-channel descriptor burst    | 200,000                     |
| `spawnlocal` | Single-worker local barrier lifecycle           | 100,000                     |
| `poolcold` | Create and ready the configured Meh background pool | `PROCS-1` workers          |
| `poolwake` | Wake an idle Meh pool and acknowledge one generation | `PROCS-1` workers        |

`poolcold` and `poolwake` are Meh-only diagnostics and appear in a separate
table. `spawnwarm` creates the pool before timing, forces publication, waits
for every task to reach a barrier, releases them together and explicitly joins
every return. Go first warms its configured OS-backed workers with temporary
locked-thread probes. `spawnlocal` permanently disables Meh worker creation
and forces Go to one execution worker, regardless of `PROCS`.

`spawnburst` preserves the old `spawn` workload and its Go equivalent for
historical comparison. Meh intentionally keeps the compiler-recognised burst
on its producer's local queue. Worker-count changes alter live concurrency, so
this row is a descriptor/local-queue diagnostic, not parallel throughput.
`spawnwarm` and `fanout` are the lifecycle and scheduler-scaling acceptance
rows. `pingpong` and `select` measure channel handoff and demultiplexing
throughput. `depth` recurses 4,000 frames, appending through a channel so
the optimizer cannot fold the recursion into a loop, and measures on-demand
stack growth against a small initial commit.

`meh/numeric_leaf.meh` is a separate Meh code-generation diagnostic with four
joined tasks. `BENCH_FAMILY=0` selects integer accumulation and parallel swaps;
`BENCH_FAMILY=1` selects ordered float64 accumulation. `BENCH_COUNT` defaults to
8,000,000 iterations per task (supported range 1–16,000,000). Both families
check their results and report elapsed nanoseconds and peak RSS. The timed
region includes spawn, numerical work, channel completion and joins, using the
ordinary dynamic worker configuration. It has no Go counterpart and is outside
the shootout runner; it does not replace the registered spawnwarm/fanout rows.

`meh/scalar_leaf.meh` is a separate scalar-call code-generation diagnostic.
Four joined tasks each run eight million bounded integer recurrence steps,
calling a small helper with a literal divisor. The checksum is checked against
an independent Go calculation. This measures scalar inlining in a programme
with coroutines; it does not replace the lifecycle or scheduler-scaling rows.
Build it separately with the checkout compiler. It reports the same elapsed
nanosecond and process peak-RSS protocol as the other Meh diagnostics.

## Running

```sh
./run.sh                 # 5 repeats, one worker thread per CPU core
REPEATS=11 ./run.sh      # acceptance sampling (paired, alternating order)
PROCS=2 ./run.sh         # pin both runtimes to 2 worker threads
PROCS=1 ./run.sh         # stable single-worker comparison
```

Builds the Meh programmes with `mehc` on PATH (override with
`MEHC=/path/to/mehc`), builds the Go programmes with `go build`, and times every
workload's own monotonic clock. Each repeat runs the pair in alternating order:
Meh then Go, followed by Go then Meh. Across the repeats the median workload
time is reported. `speed x` is Meh time divided by Go time (1.00 = parity, >1 =
slower). Every comparative row also reports p95 and maximum duration plus the
maximum observed peak RSS for both implementations.
Results stream after each workload completes, in acceptance-first order:
`spawnwarm`, `fanout`, `mass`, `pingpong`, `select`, `depth`, `spawnburst` and
`spawnlocal`; the Meh-only `poolcold` and `poolwake` diagnostics are reported
last. It deliberately does not invoke a shell timing command.

Dense arena stacks are enabled by default. Set `MEH_ARENA=0` to exercise the
private growable-stack fallback. `MEH_ARENA_SIZE` values below the safe arena
minimum are ignored and use the safe default.

The timing columns use integer nanoseconds below one millisecond and
three-decimal milliseconds otherwise. Set `MEH_CORO_STATS=1` to print runtime
allocation and queue counters for Meh workloads. Peak RSS is emitted by each
workload itself and is shown alongside the timings; no shell timer is involved.
Set `FIXED_WORKERS=1` to pass `--workers "$PROCS"` to Meh builds for fixed-worker
A/B measurements; dynamic worker selection is the default and is the acceptance
mode. Fixed builds still start workers lazily when the benchmark runs.

The ordinary runner uses compiler discovery for standard libraries and shared
providers. Its temporary cache does not prove that these came from the checkout;
`MEH_RUNTIME` selects C++ source only for the frozen bootstrap compiler. The
footer reports the compiler hash, requested backend and runtime-library override.

For a native compiler regression investigation, use the separate backend control:

```sh
MEHC=/path/to/fresh/mehc BASELINE_MEHC=/path/to/preserved/mehc \
  RESULT_DIR=/tmp/coro-backends bash ./backends.sh
```

This builds the eight unchanged workloads with the checkout standard library,
embedded native baseline/candidate providers and fresh candidate LLVM providers,
all at balanced optimisation with dynamic workers. All builds finish before the
eleven alternating samples at 1, 2, 4 and 10 workers. The fresh results directory
retains compiler/source/provider/binary hashes, verbose build commands and logs,
raw stdout/stderr, samples and median/p95/peak-RSS summaries. `BENCH_TASKS`,
`WORKERS`, `REPEATS` and workload arguments narrow a diagnostic; acceptance uses
the ordinary workload sizes and at least eleven samples. A baseline executable
must have its own recorded compiler-source provenance; its binary hash alone
does not establish which sources built it. Shared-provider installation checks
remain a separate gate.

Use `PROCS=1,2,4,10` on Darwin and `PROCS=1,2` on Linux for the standard
scaling matrix. Always compare runs with the same `PROCS` value. `spawnlocal`
is explicitly single-worker; other comparative rows use the configured pool.

## Scalability survey

`scale.sh` is the separate task-count survey. It runs the four scheduler
shapes that need a size curve: local spawn (`spawnlocal`), published spawn
(`spawnwarm`), held coroutines (`mass`) and recursive publication (`fanout`).
It compares Meh and Go at 10K, 50K, 100K, 250K, 500K, 1M and 2M tasks by
default:

```sh
REPEATS=3 PROCS=10 ./scale.sh
REPEATS=1 ./scale.sh          # a quicker full-range survey
./scale.sh --smoke            # 10K and 50K only
```

Each row reports the median nanoseconds per task, tasks per second, median
peak RSS and incremental bytes per task since the preceding size. The first
row for each workload has no incremental value. Each size runs in a fresh
process, so RSS growth captures the additional process memory attributable to
the extra tasks rather than a cumulative in-process high-water mark. Override
the standard sequence with a strictly increasing `TASKS` list when narrowing a
follow-up measurement. The workloads honour `BENCH_TASKS`, while keeping their
normal 100,000-task default when it is unset.

## CPU profiling

Profile all Meh workloads with the built-in bounded sampler:

```sh
MEH_LLVM_PREFIX=/opt/homebrew/opt/llvm@23 ./profile.sh
PROCS=2 PROFILE_INTERVAL_US=500 ./profile.sh
PROFILE_TIMEOUT_S=20 ./profile.sh spawnburst mass
```

Pass workload names to profile only those programmes. `PROFILE_TIMEOUT_S`
bounds each CPU, stats, timing and trace pass independently; a timed-out pass
is reported with its artefacts retained in `PROFILE_DIR`. Set `PROFILE_DIR` to
retain the reports elsewhere. Set `TRACE_SAMPLE_CAPACITY` when
profiling very event-heavy workloads; the default is 100,000 events. The
CPU pass measures samples and resolves generated Meh and runtime symbols. A
separate trace pass writes a
bounded scheduler trace containing coroutine IDs and run/park/wake transitions;
`trace-report.sh` reports park-to-wake and wake-to-run latency. This makes CPU
hotspots and scheduler waiting measurable without an external timer.
With no workload arguments, profiling includes `spawnwarm` and `fanout` as well
as the broader scheduler and channel set. Set `FIXED_WORKERS=1` to profile a
fixed-worker Meh build; otherwise profiling remains dynamic.

## Results

See [the efficiency investigation](efficiency.md) for the corrected baseline,
isolated experiments, acceptance results and remaining bottlenecks.

## Optional protections

```sh
MEHC=/path/to/fresh/mehc PROCS=10 REPEATS=11 ./protections.sh
CONFIGURATIONS='full clear arithmetic' ./protections.sh spawnwarm fanout
```

The default compares ordinary release builds, full-runtime control, storage
clearing, arithmetic checks, address sanitizer linkage, race detection, leak
reporting, checked (address/arithmetic/clear/leak) and race-checked
(race/clear/leak). `CONFIGURATIONS` selects configurations; ordinary is always
included as the denominator. Arguments or `WORKLOADS` select existing
workloads. `PROCS`, `FIXED_WORKERS`, `BENCH_TASKS` and `--opt=balanced` stay identical across
configurations. Profiling and inherited optional protections are cleared
before each configuration's settings are applied. Mandatory checks remain on.

Each repeat rotates the execution order. Columns report median, nearest-rank
p95, maximum workload time (nanoseconds), maximum peak RSS (bytes), and median
time/peak-memory ratios against ordinary Meh. At eleven repeats p95 is the
maximum. Go remains a separate comparison through `run.sh`.

Use a fresh `RESULT_DIR` to retain binaries, configuration-specific caches,
exact compiler/linker commands, activation logs and raw samples. Capture stdout
to retain the summary. `TIMEOUT_S` bounds each execution (default 60 seconds).
Unsupported native race targets are explicit omissions. Builds, missing
activation, sanitizer findings, leak findings and timeouts are failures; other
configurations continue, and any failure makes the script exit unsuccessfully.
Failed configurations do not receive reassuring cost ratios.

Coverage is deliberately explicit:

- ASan currently supplies linked interceptors. Stage 2 does **not** instrument
  generated Meh loads/stores, its mmap-backed allocator slabs or migrating
  coroutine stacks. This is not the cost of full ASan memory checking.
- UBSan checks generated signed addition, subtraction and multiplication for
  overflow. Existing overflow fixtures verify activation.
- TSan instruments generated user code and selected runtime synchronisation
  wrappers, with fiber annotations. The intentional race fixture must fail
  with a data-race report. Runtime bookkeeping is not generally instrumented.
- Leak mode reports tracked ARC objects, not every raw allocation. An existing
  class-cycle fixture verifies activation. Findings in benchmark runs remain
  failures, even when the program exits successfully.
- Clear mode scrubs inactive coroutine storage. A separate stats run verifies
  actual scrubbed bytes; it is not included in timing samples. See
  [coroutine security](../../meh-docs/coroutine-security.md) for its limits.

## Historical results

Historical baseline: Apple M1 Max, 10 cores, macOS, Go 1.26.5, Meh `6f572c6`.

```
bench          meh         go        meh (MB)     go (MB)   speed x     mem x
mass           150.000ms   110.000ms      432         268      1.36      1.61
pingpong       110.000ms   250.000ms        2           4      0.44      0.49
select          30.000ms    70.000ms        2           4      0.43      0.49
depth           30.000ms    50.000ms       55          68      0.60      0.82
spawnburst     260.000ms   70.000ms       20          11      3.71      1.73
```

The current runner reports workload-owned monotonic timings. Memory is
reported through Meh runtime counters with `MEH_CORO_STATS=1`; it is not
estimated by a shell timer.

### Memory-overhaul guard run

The post-overhaul stage-2 compiler was compared with the pre-overhaul guard
numbers using three repeats and ten workers (`PROCS=10`):

```
bench          meh         go        meh (MB)     go (MB)   speed x     mem x
mass           103.067ms    96.228ms         198         267      1.07      0.74
pingpong       411.637ms   308.973ms           2           4      1.33      0.44
select         153.569ms    73.251ms           2           4      2.10      0.44
depth           224000ns    278000ns           2           4      0.81      0.45
spawnburst      72.678ms    85.307ms          40          12      0.85      3.43
```

Against the supplied pre-overhaul Meh timings, the changes are +3.2% for
`spawnburst`, +3.9% for `pingpong`, −0.5% for `mass`, +6.2% for `depth` and +4.2%
for `select`. The reported Meh memory remains 40, 2, 198, 2 and 2 MB
respectively, so no workload regressed beyond the guard threshold.

## Reading the results

- **Channel handoff and select are Meh's strong point.** `pingpong` and
  `select` run ~2x faster than Go with less than half the memory. Meh's
  channels are a direct handoff with a single scheduler lock and no per-message
  GC, and a gated worker signal adds parallelism only when a producer's queue
  is backlogged.
- **Held-coroutine workloads now approach Go.** Dense 2KB arena slots cut
  per-coroutine memory sharply and remove the per-slot mprotect syscalls. A
  coroutine that outgrows its slot migrates to a private growable stack.
- **Use controlled rows for conclusions.** `spawnwarm` includes creation,
  barrier arrival, simultaneous release and task return with a warm pool;
  `fanout` measures genuine multi-producer scheduler scaling. `spawnburst`
  remains useful only for local descriptor and queue behaviour.
- **Per-coroutine memory is a few KB on Apple Silicon.** Each shallow Meh
  coroutine starts in a dense 2KB arena slot. Go packs many goroutine stacks
  into shared spans; Meh wins where stacks are few and deep, Go where they are
  many and shallow.
- **Deep recursion is cheaper in Meh.** At 1M frames Meh grows its stack on
  demand to ~55MB in 0.03s versus Go's ~67MB in 0.05s, and the compiler folds
  simple accumulator recursions into loops outright.

## Stack model notes

New coroutine stacks are dense 2KB slots carved from shared arena chunks, so a
shallow coroutine shares its page with neighbours.
Every generated function starts with a prologue check that compares the stack
pointer against the current coroutine's per-thread limit and calls
`meh_morestack` when the slot is nearly full; that hook migrates the coroutine
onto a private growable stack, rewriting the stack pointer, frame pointer and
saved frame pointers so execution resumes cleanly. A private stack starts with
256KB committed inside a 64MB reserved region and commits more on demand from
the same hook or a SIGSEGV/SIGBUS handler that runs on a dedicated per-thread
alternate stack. The reservation bounds how deep a single coroutine may
recurse; raise it with `MEH_STACK_LIMIT` (bytes), and disable the arena with
`MEH_ARENA=0`. On Apple Silicon the initial commit must be rounded to the 16KB
hardware page.
