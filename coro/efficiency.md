# Coroutine efficiency and safety

The [streaming numeric-copy change](../gzip/results/stream-short-copy-2026-10-18/README.md)
uses leaf numeric helpers for match and stored copies directly from the reader.
Seventy-five paired joined-task runs improve all 22 inputs against both baseline
controls, including 11.0% on mixed input, 14.4% on repeated text and 2.0% on random
input. Ordinary streaming also improves. Coroutine RSS medians vary by one page
(-16 to +16 KiB), with no new heap buffer. Guarded-copy, metadata/error-state
models and exact output checks pass, alongside native/LLVM codec and streaming
suites. This improves gzip work inside a coroutine; scheduler code is unchanged.

The [memory table-pointer change](../gzip/results/lookup-pointers-2026-10-18/README.md)
removes repeated checked table lookups within decoding. Seventy-five paired
joined-task measurements save 8.5% on mixed input and 13.4% on repeated text;
375-run checks find no repeatable loss on ambiguous inputs. Peak RSS medians
rise 16 KiB, with no new heap buffer. This improves decoder work inside a
coroutine programme; scheduler code is unchanged.

The [memory inflate copy helper](../gzip/results/memory-copy-2026-10-18/README.md)
gives its numeric loop independent register allocation, including in coroutine
programmes. Direct arithmetic for four bounded short periods keeps the helper
a leaf. A joined-task decode fixture measures the resulting application work;
native coroutine guard tests verify overlap, bounds and zero leaks. This is a
gzip-library change; scheduler code is unchanged. Seventy-five paired runs
measure 12.9% less time on mixed input and 18.5% on repeated text, with no
repeatable loss after 375-run checks of ambiguous cases.

The [immediate-shift compiler trial](../darwin-arm64/performance/results/immediate-shifts-2026-10-18/README.md)
reduces a private integer-mixing coroutine kernel's time by 22.6–23.1%, with
equal median RSS. It is rejected because of repeatable gzip losses on other
inputs. No scheduler gain is claimed; the record retains matched controls,
reference values, native/LLVM checks and compiler fixpoint evidence.

The [coroutine scalar-inlining change](results/coro-scalar-inline-2026-10-18/README.md)
removes the coroutine exclusion from the existing small, scratch-free integer
expression subset. Final-source paired measurements reduce the four-task
scalar-helper benchmark time by 30.7–31.2%, with equal median peak RSS.
The registered scheduler/channel/numerical controls and three gzip fixtures
retain identical binaries within matched compiler pairs. The permanent edge,
fallback and diagnostic regression, existing coroutine suites and a fresh native
three-generation compiler fixpoint pass. This is a numerical code-generation
gain within coroutine programmes; no scheduler throughput or memory gain is
claimed.

The [CAS-first metadata-lock trial](results/cas-first-lock-2026-10-18/README.md)
is rejected. Trying acquisition before polling gives modest multiworker gains,
but 51-pair confirmation finds single-worker pingpong 7.3% slower. Identical-file
controls stay within 0.6%. Its 16 KiB pingpong RSS saving therefore fails the
speed requirement; other lifecycle cells show no general memory saving.
Production lock code is unchanged. The record retains 968 timed executions,
72 warmups, private source/assembly, identities and all timing/RSS distributions.

This report separates memory-safety repairs from throughput experiments. It
records the retained implementation at commit
`4a7c2ce31135c535248f5f3b82e035ef1c65aeda`; the compiler was built from that
source before commit and reported `v0.55.0-dirty`.

## Method and provenance

Measurements ran on an Apple M1 Max (10 cores), Darwin 25.6 ARM64, with Homebrew
LLVM 23.1.0 and Go 1.27.1. Builds, module caches and runtime libraries used
isolated temporary directories. Workload sources were unchanged. Ordinary
builds used `-O2`, the automatic runtime and dynamic `MEHPROCS`; timings did not
set `--workers`.

Acceptance timings alternate the compared binaries and pair repeats. Values
below are medians; RSS is MiB. p95 uses nearest rank. Profiling, task counters
and protection builds are separate from ordinary timings. Raw samples and
configuration details are linked in each section.

## Repairs and retained changes

The ordinary linker once included ThreadSanitizer because it searched
unoptimised IR for `__tsan_` declarations, including unused ones. It now checks
actual object references. Ordinary scope-count reads use an atomic load; race
build annotations and locked completion checks remain.

Eleven paired runs with ten workers show the fixed process overhead removed by
that repair:

| Workload | Original median (ms) | Fixed median (ms) | Original peak (MiB) | Fixed peak (MiB) |
| --- | ---: | ---: | ---: | ---: |
| spawnwarm | 165.168 | 169.824 | 247.969 | 218.828 |
| fanout | 18.814 | 19.206 | 31.375 | 2.094 |
| mass | 66.229 | 66.187 | 225.297 | 197.797 |
| pingpong | 164.145 | 162.987 | 29.156 | 1.641 |
| select | 32.191 | 32.185 | 29.141 | 1.656 |
| depth | 0.117 | 0.113 | 29.344 | 1.844 |
| spawnburst | 25.311 | 25.237 | 67.500 | 39.984 |
| spawnlocal | 68.188 | 66.413 | 245.172 | 217.656 |

The repair removes roughly 27–29 MiB of fixed overhead; it does not establish a
throughput gain. At 10K, 100K and 2M tasks, spawnwarm RSS fell by roughly the
same amount, indicating fixed process overhead rather than per-task growth.
See [original/fixed samples](results/efficiency-2026-09-05/original-fixed.tsv)
and [task-count samples](results/efficiency-2026-09-05/tasks.tsv).

Other retained changes pass correctness checks but do not all improve speed:

- Bounded ARM64 bulk zeroing replaces bytewise loops. Guard-page/range tests
  and Darwin, Linux, FreeBSD and OpenBSD assembly checks pass. A narrower byte
  tail showed inconsistent timing gains and was dropped.
- Polling the allocator lock before CAS improved isolated spawnwarm medians by
  2.5% and 5.3% in separate eleven-repeat comparisons.
- Passing channel, mutex and waitgroup pointers through the existing word ABI
  avoids temporary argument packing for up to four such arguments.
- Releasing packed heap arguments earlier reduced RSS, but regressed timing at
  one and two million tasks and with two to four workers. That experiment and
  its helper were removed.

Several other cache-line and scope-sharing experiments did not show repeatable
independent gains and were dropped. Raw comparisons are in
[experiments.tsv](results/efficiency-2026-09-05/experiments.tsv).

## Final acceptance timings

Eleven paired repeats at ten workers:

| Workload | Fixed median (ms) | Retained median (ms) | Change | Fixed/retained p95 (ms) | Peak RSS (MiB) |
| --- | ---: | ---: | ---: | ---: | ---: |
| spawnwarm | 166.784 | 155.637 | -6.7% | 177.077 / 191.408 | 218.703 / 218.672 |
| fanout | 23.089 | 19.591 | -15.2% | 25.669 / 25.916 | 2.094 / 2.078 |
| mass | 66.369 | 65.791 | -0.9% | 67.331 / 66.432 | 197.797 / 197.797 |
| pingpong | 165.619 | 167.954 | +1.4% | 166.619 / 170.475 | 1.641 / 1.656 |
| select | 32.955 | 33.037 | +0.2% | 33.128 / 33.352 | 1.656 / 1.641 |
| depth | 0.115 | 0.111 | -3.5% | 0.136 / 0.119 | 1.844 / 1.859 |
| spawnburst | 25.436 | 25.896 | +1.8% | 25.718 / 26.152 | 39.984 / 39.969 |
| spawnlocal | 67.036 | 67.877 | +1.3% | 67.682 / 69.703 | 217.656 / 217.641 |

A follow-up of 33 paired repeats did not reproduce the suspected fanout timing
tail. At ten workers, fixed/retained medians were 175.394/168.347 ms for
spawnwarm and 22.202/21.873 ms for fanout. The changes are modest; a repeatable
cumulative 10% gain on both target workloads was not established. See
[acceptance.tsv](results/efficiency-2026-09-05/acceptance.tsv) and
[follow-up samples](results/efficiency-2026-09-05/followup-10.tsv).

At ten workers, the separate Go comparison measured Meh/Go median times of
162.375/103.787 ms for spawnwarm, 20.513/13.857 ms for fanout,
65.616/105.829 ms for mass, 168.547/284.163 ms for pingpong,
33.014/69.973 ms for select, 0.112/0.279 ms for depth,
25.291/65.583 ms for spawnburst and 67.765/167.620 ms for spawnlocal. This is
a distinct compiler and workload comparison, not a parity gate. Raw samples are
in [go.tsv](results/efficiency-2026-09-05/go.tsv).

Worker scaling is not monotonic. Eleven paired samples gave these corrected /
retained medians in milliseconds:

| Workers | spawnwarm | fanout |
| ---: | ---: | ---: |
| 1 | 72.371 / 72.063 | 10.704 / 10.287 |
| 2 | 97.766 / 100.153 | 15.567 / 17.688 |
| 4 | 125.466 / 108.120 | 21.747 / 19.964 |
| 10 | 165.561 / 164.800 | 19.481 / 22.314 |

See [worker samples](results/efficiency-2026-09-05/workers.tsv). The task-count
survey is a one-run RSS study, not a timing comparison. Retained spawnwarm used
about 218.6 MiB at 100K tasks and 4,293.5 MiB at 2M tasks.

## Protection checks and findings

Protection costs were measured in eleven rotated repeats at ten workers. Each
cell is median milliseconds / peak MiB:

| Configuration | spawnwarm | fanout |
| --- | ---: | ---: |
| Ordinary | 179.977 / 218.813 | 22.233 / 2.078 |
| Full control | 174.304 / 218.859 | 17.315 / 2.109 |
| Clear | 162.940 / 218.922 | 22.523 / 2.328 |
| Arithmetic | 171.697 / 220.766 | 19.927 / 4.125 |
| Address | 166.550 / 225.859 | 21.656 / 9.766 |
| Race | 1712.293 / 4230.047 | 389.820 / 81.203 |
| Leak, checked, race-checked | **Failed** | Not measured |

Full raw data, flags and summaries are in
[protections.tsv](results/efficiency-2026-09-05/protections.tsv) and
[protections.txt](results/efficiency-2026-09-05/protections.txt). ASan here is
interceptor-based; it does not instrument every generated Meh memory access.
Short runs can vary with layout and scheduling, so lower protection times do
not imply that protection makes a program faster.

Leak mode reported 27 objects / 1,407 bytes in spawnwarm. Checked and
race-checked modes reported 68 objects / 3,501 bytes in a separate stats run.
These configurations failed and are not presented as passing measurements.
Intentional cycle, overflow and race fixtures confirmed the protections were
active.

The protection work also found two scrubbing races: active arena slots could be
confused with retired migration slots, and stack memory could be scrubbed after
publishing its descriptor to another worker. Both fixes scrub before storage is
released or published. Recursive-clear, secrecy, arena-growth and worker-count
checks pass.

## Remaining design questions

Fanout still performs contended cross-worker updates to live counts, completion
counters and waitgroups. Any worker-local batching design needs a clear proof of
quiescence and publication visibility. Spawnwarm still contends on lifecycle,
registry, channel and allocator locks; allocation batching and registry
sharding need explicit cancellation and reclamation rules.

Repeated stack-growth checks remain after helper inlining. Removing them needs a
frame-bound proof. Leak reporting and TSan annotations for reused raw coroutine
storage also need separate investigation. Do not suppress these findings or
weaken safety checks to improve benchmark scores.

## Verification

The compiler self-hosted. Ordinary and full-runtime binaries passed the unwanted
TSan-link dependency checks; explicit race mode detected the intentional race.
Channel close, cancellation, join waiters, detached managed arguments, deadlock,
arena growth, secrecy, profiling and synchronization checks passed. Native
zeroing range/guard-page tests and ARM64 assembly checks passed for Darwin,
Linux, FreeBSD and OpenBSD.

The complete nine-configuration protection comparison returned failure for the
leak findings above. It is a report of both accepted changes and unresolved
findings, not an all-passing test run.

## Arm64 codegen rebaseline, 17 October 2026

This comparison isolates the guarded stack-forwarding and frame-compaction
pipeline, before runtime or scheduler changes. The baseline compiler source is
`0ac88928`; candidate compiler sources match `60ab5d7d`. Both compile unchanged
registered `fanout.meh` and `spawnwarm.meh`, using the same checkout standard
library, full static runtime, static standard library and balanced policy.
No larger-arena override, fixed-worker build, diagnostics or profiling is used.
The host is an Apple M1 Max, macOS 26.7.1 / Darwin 25.6 arm64, LLVM 23.1.3.

Eleven alternating paired repeats use dynamic `MEHPROCS=1,2,4,10` and
`BENCH_TASKS=10000,100000`. Every execution checks the completion count, empty
stderr and successful exit. At eleven repeats, nearest-rank p95 is the maximum.
Raw [samples](results/arm64-stack-2026-10-17/samples.tsv) and
[summary](results/arm64-stack-2026-10-17/summary.tsv) retain both task counts,
tails and peak memory. Compiler hashes are in the companion
[codegen record](../darwin-arm64/performance/results/stack-2026-10-17/compilers.sha256).

At 100,000 tasks, median and p95 times are milliseconds; RSS is maximum MiB
across all repeats:

| Workload | Workers | Baseline / candidate median | Speedup | Baseline / candidate p95 | Baseline / candidate peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| fanout | 1 | 621.253 / 20.819 | 29.8× | 682.398 / 22.314 | 16.47 / 16.44 |
| fanout | 2 | 403.734 / 26.691 | 15.1× | 444.716 / 57.998 | 18.81 / 18.64 |
| fanout | 4 | 387.256 / 66.888 | 5.8× | 401.736 / 75.772 | 17.91 / 17.61 |
| fanout | 10 | 667.695 / 102.935 | 6.5× | 797.577 / 150.444 | 19.14 / 20.05 |
| spawnwarm | 1 | 710.652 / 80.042 | 8.9× | 869.037 / 100.888 | 218.39 / 218.38 |
| spawnwarm | 2 | 628.413 / 88.225 | 7.1× | 681.103 / 103.618 | 218.61 / 218.58 |
| spawnwarm | 4 | 525.910 / 93.816 | 5.6× | 589.391 / 113.064 | 218.86 / 218.77 |
| spawnwarm | 10 | 757.708 / 127.028 | 6.0× | 764.352 / 157.344 | 219.27 / 218.89 |

The emitted `Fanout` frame falls from 1,024 to 160 bytes; its stack-growth
request falls from 1,792 to 928 bytes, fitting the default 1,600-byte arena
slot. This resolves the documented frame/arena mismatch through code generation.
It does not establish that migration disappears from other call paths; explicit
migration counters and per-lock profiling remain needed. The ten-worker fanout
peak rises by about 0.9 MiB despite the speed gain; there is no general memory
reduction claim. Spawnwarm continues to use roughly 219 MiB at 100,000 tasks.
These results are separate from the older compiler/runtime comparisons above,
and do not replace their unresolved protection findings.

## Numeric allocation and NEON follow-up

At compiler source `b48413c5`, repeat the registered benchmarks with one
preserved compiler selecting `stack` or `neon`, the latter including numeric
local allocation. Runtime sources and flags match the preceding rebaseline.
Eleven paired repeats cover both task counts and all four worker counts;
[samples](results/arm64-neon-2026-10-17/samples.tsv) and
[summary](results/arm64-neon-2026-10-17/summary.tsv) retain all measurements.
The generated application objects are byte-identical between selectors:
fanout SHA-256 `1391a413fc666a8d1c3abd1b9d28012f72dd77eca5978caad3148cbbba13fe0e`,
spawnwarm `445281a3c5075d38f0e5e0b117dbbe21a6ebb3bd9d95168c88fe6cbcba1fdbf6`.
The two LLVM-built runtime object instruction sections also match, SHA-256
`f6327ad82adc993991ccd909a6ecd1a10bc871f0225f7563e83d907b63e1c7cd`.
The initial allocator/vector category deliberately excludes coroutine frames.

One-worker 100K medians are effectively unchanged: fanout 19.779 / 19.747 ms,
spawnwarm 75.999 / 75.226 ms. Several two/four-worker cells nevertheless showed
>5% differences. Fifteen further paired repeats at two and four workers are in
[confirmation samples](results/arm64-neon-2026-10-17/confirmation-samples.tsv)
and [summary](results/arm64-neon-2026-10-17/confirmation-summary.tsv).
Four-worker fanout 100K reverses from 35.806 / 42.717 ms initially to
43.107 / 36.037 ms; spawnwarm 100K reverses from 59.886 / 78.885 ms to
72.967 / 69.492 ms. Some smaller cells and two-worker spawnwarm remain slower.
There is no consistent additional coroutine gain, and these differences are
not treated as a passing regression gate.

Separate static-runtime cache directories leave different diagnostic string
paths in otherwise matching runtime objects; linked disassembly shows changed
constant addresses even though the application objects and runtime instruction
bytes match. The static-runtime directory key also currently uses the caller's
direct-pipeline identity despite compiling that dependency with LLVM. A common
archive and an identical-executable control are the next checks before blaming
these mixed differences on allocation/vectorisation or changing the scheduler.
Preserve both timing sets; do not discard the slow cells or change the registered
spawn/detach workload to obtain a more favourable comparison.

An identical-executable control then ran the same baseline executable at the
same path for both labelled groups, in fifteen alternating paired repeats at
two/four workers. All completion counts and stderr checks passed. The
[control samples](results/arm64-neon-2026-10-17/identical-control-samples.tsv)
and [summary](results/arm64-neon-2026-10-17/identical-control-summary.tsv) show
large differences without any code change: four-worker fanout 100K medians
47.999 / 57.234 ms (+19.2%), four-worker spawnwarm 10K 9.722 / 11.015 ms
(+13.3%), and two-worker spawnwarm 100K 70.415 / 64.015 ms (-9.1%). This confirms
substantial scheduler/host variation at these worker counts; it does not prove
that every comparison difference is noise. Keep the shared-archive follow-up
separate and do not attribute this control to an optimiser or runtime change.

## Shared metadata-lock diagnostics after codegen

The source-`63791ace` codegen baseline was then profiled using a private runtime
copy and the [native lock sampler](lock-profile.md). Dynamic worker counts
1/2/4/10 and 100,000 registered tasks ran separately at timer sampling rates
128 and 1024. All sixteen runs completed, with paired wait/hold samples, no
untracked hooks or clock errors. The native four-thread accounting check
verified exactly 40,000 acquisition/wait/hold pairs. The retained
[summary](results/lock-profile-2026-10-17/summary.tsv), reports and source/tool
hashes describe instrumented diagnostics, not ordinary timing evidence.

At two/four/ten workers fanout records exactly 200,004 lifecycle-lock
acquisitions per run. At rate 128, lifecycle CAS failures rise from 4,721 to
393,550 to 1,502,463; polling iterations rise from 35.1 million to 220.5 million
to 1.665 billion. At rate 1024 the corresponding counts are 4,139/383,651/
1,537,570 failures and 33.3 million/145.2 million/1.739 billion polls. Spawnwarm
also concentrates shared metadata contention on that lock: four-worker rate-128
counts are 137,073 failures and 103.5 million polls, versus 1,259 failures and
0.793 million polls at the descriptor-pool lock. This supports investigating
shorter lifecycle critical sections before changing pool synchronisation.

Object-local locks and native queue locks are excluded; this does not rank them
against the lifecycle lock. Instrumentation adds calls, counter traffic and
stack pressure, and sampled maxima include pre-emption. Wait-time estimates
vary substantially between rates. Require unchanged-workload paired timing,
cancellation/join safety and publication proofs before retaining a change.
The initial all-address sampler exhausted its bounded table in spawnwarm;
restricting the diagnostic to the six shared metadata locks avoids recording
an unbounded history of object-local addresses. No production lock or scheduler
change is established by these diagnostic runs.

An isolated registry-growth trial then skipped initialising old-prefix entries
that the following array-copy loop overwrites. Growth/join/cancellation checks
passed across four dynamic worker counts, with matching caller objects, but
eleven paired timings did not establish an aggregate benefit: one-worker fanout
100K changed 21.060 to 20.886 ms, while four-worker fanout changed 70.489 to
76.157 ms. Spawnwarm was similarly mixed, and memory did not improve. The
change is **not retained**; its [full record](results/registry-suffix-2026-10-17/README.md)
preserves all cells and the rejected patch. No confirmation run or resolved
multiworker regression is claimed for this trial.

A separate two-site publication trial moved registered-spawn enqueueing outside
the lifecycle lock, retaining locked IDs, counts and registry insertion. The
initial eleven-pair run and a fifteen-pair confirmation against the C-argument
codegen baseline both passed lifecycle checks and kept caller objects identical
within each comparison. Confirmed spawnwarm 100K improves from 127.261 to
117.611 ms at ten workers, but fanout 100K regresses from 29.081 to 32.576 ms at
four workers; some initial/confirmed cells reverse signs, and four-worker
spawnwarm's p95 worsens. The change is **not retained**. The
[publication record](results/publication-2026-10-17/README.md) preserves all
832 ordinary runs, both compiler baselines, tails and memory. Shorter lock hold
time alone does not justify changing publication or scheduling behaviour.

After the current compiler's native fixpoint, a separate Darwin trial replaced
the metadata unlock CAS with the existing out-of-line `stlr` leaf helper. All
32 lifecycle checks and 480 fifteen-pair benchmark executions completed, with
identical caller objects, but large spawnwarm medians regressed by 9.8% and
16.8% at four and ten workers. Fanout was mostly flat. This change is **not
retained**; the [release-call record](results/release-call-2026-10-17/README.md)
keeps the regressions, tails, memory and source identities. Fewer instructions
did not establish an aggregate gain once the call was introduced.

## Five inline arguments — 18 October 2026

Registered direct Darwin/arm64 calls with exactly five cleanup-free raw words
now avoid the argument heap allocation. The fifth word temporarily uses the
embedded waiter slot until the entry wrapper loads and clears it. The
descriptor stays 200 bytes and the wrapper retains its existing tail branch
without adding a frame. Managed, indirect and scoped/discarded calls keep their
existing paths; IDs, detach calls, queue publication and lifecycle locking are
unchanged.

The [complete record](results/inline-five-2026-10-18/README.md) preserves initial
eleven-pair measurements, fifteen-pair investigations, fifty-one-pair
confirmation and current-source/LLVM comparisons. In the current-source
51-pair native collection at 100,000 tasks, packed/inline spawnwarm medians were
76.015/73.733, 60.090/55.909, 56.392/53.174 and 131.433/125.767 ms at 1/2/4/10
dynamic workers. Peak RSS fell by roughly 6.4–6.7 MB. Fanout medians remained
within 2% of their controls. An apparent small four-worker tail regression
did not repeat in a targeted 101-pair check; all earlier noisy observations
remain in the record.

Separate statistics confirm that spawnwarm's 100,000 packed spawns become
100,000 direct spawns. One-worker parked stack mean/max remain 368 bytes and
arena allocation remains 160,432,128 bytes in both diagnostic runs. These
instrumented observations support the unchanged-frame mechanism; their
timings and RSS are excluded from the ordinary comparison.

A second five-word-only experiment moved untraced publication outside the
lifecycle lock and retained locked tracing to avoid overwriting cancellation
flags. It passed correctness/sanitiser checks but added little median benefit
and worsened a fanout tail, so it is **not retained**. The basic inline path
passed current-source argument/ownership/cancellation/stack/trace tests,
ASan/TSan, shared-runtime compatibility, frozen-source compatibility and the
native self-hosting fixpoint. New Linux execution coverage remains pending.

## Numerical leaf allocation, 18 October 2026

Coroutine-bearing programs previously disabled numeric-local register allocation
globally. Call-free functions can now use it: their locals cannot be live in
relocatable saved GPRs across a call or suspension. Existing escaping-address,
cleanup/frame and ABI exclusions remain. Entry growth checks use the final
frame, including register saves. This phase changes code generation only.

The separate four-task numerical diagnostic, with 16 million iterations per
task and eleven paired repeats at 1/2/4/10 dynamic workers, improves integer
medians by 52–53% and ordered float64 medians by about 43%. Peak RSS matches.
LLVM remains faster in both families. These results measure numerical work
within coroutine programs and do not establish a scheduler improvement.

The unchanged registered fanout/spawnwarm benchmarks were rechecked at 10K and
100K tasks with eleven, fifteen and fifty-one pairs. Apparent regressions in
two-worker cases did not repeat. A four-worker 100K fanout median increased in
the fifty-one-pair set, then measured 46.439/44.983 ms in a targeted 101-pair
check of the same baseline/candidate binaries; p95 was 66.342/66.949 ms. No
repeatable regression above 5% remains in this acceptance set. All observations,
including earlier regressions, are retained in the
[complete record](results/leaf-allocation-2026-10-18/README.md).

The new 32-case GPR/SIMD/call-fallback/small-arena regression, existing allocation,
machine, NEON and 69-case coroutine suites pass. Current sources also pass frozen
compiler compatibility and the native three-generation fixpoint. This phase
does not extend the previous SDK, debug, sanitiser or Linux execution coverage.

## Forwarding from preserved registers: follow-up investigation

The pending forwarding experiment remembers a preserved source register after
copying its value into a stored expression temporary. It can reuse that source
when the expression register is overwritten, retaining stores and the existing
call, unknown-memory and control-flow boundaries. Its separate
[record](results/preserved-registers-2026-10-18/README.md) preserves numerical
measurements, a longer floating-point tail investigation and identical-executable
lifecycle controls. The current-source
[compiler pipeline-cost comparison](../selfhost/results/codegen-2026-10-18/README.md)
and focused safety checks have since completed. An old/new builder execution
comparison and a refreshed full native fixpoint remain open; the recorded
fixpoint predates the compression updates.

The four-task numerical fixture runs 16 million iterations per task, with eleven
rotating repeats at each dynamic worker count. Integer medians in milliseconds
are 90.976 → 71.802, 68.831 → 53.779, 68.717 → 53.930 and 69.063 → 54.196 at
1/2/4/10 workers, respectively: an additional 21–22% reduction. Process peak RSS
matches at 1,696/1,744/1,776/1,904 KiB. Ordered float64 medians remain flat;
51 subsequent repeats put every median and p95 difference within 0.5%, with
matching process and externally accounted memory. Both families remain slower
than LLVM. This is generated numerical-code performance, not a scheduler gain.

Refreshed native/LLVM machine and allocation units pass. The coroutine leaf
suite passes all 32 worker/arena combinations and its GPR/SIMD/frame/call-fallback
checks. The 69-case argument/FP/cancellation/reuse/stack/trace suite also passes
with zero leaks, using the current standard library. These checks do not extend
SDK, debug, sanitiser or Linux execution coverage.

The registered fanout/spawnwarm caller objects and normalised executables match
between baseline and candidate. Fifteen alternating control pairs then execute
the same baseline file at the same absolute path for both labelled groups.
All 480 runs complete with correct counts and empty stderr. Even this identical
control shows +30.6% in the four-worker 10K fanout median and +16.6% in the
two-worker 100K median. Preserve these controls when investigating lifecycle
regressions; they show substantial timing variation without a code change.

The subsequent [cached-FP experimental checkpoint](results/cached-fp-2026-10-18/README.md)
records eleven rotating repeats per configuration. Direct cached operands plus
in-place FP updates reduce the four-task float64 kernel's median by about 57%
against the committed forwarding baseline, with matching process peak RSS and
roughly unchanged integer medians. LLVM remains about 7% ahead. Register caching
alone was flat; general FMOV literal selection was slower and was rejected.
The source patch is archived for further validation and is not enabled in the
compiler. Focused loop, FP edge and register-guard checks pass; broader workload
and safety validation and the refreshed native fixpoint remain open. This does
not establish additional registered spawn/fanout or scheduler gains.

The cached-FP candidate is now integrated; its
[integration record](results/cached-fp-integration-2026-10-18/README.md) preserves
ABI, debug, ASan/UBSan/TSan, conservative-policy and cache checks plus an isolated
compiler/tool/library installation. The expanded numeric suite passes 80
pipeline/worker/arena configurations, including excess FP register pressure and
nested loops. A separate seven-repeat nine-workload comparison reports a 17%
general FP improvement and flat other medians. Existing memory measurements
match; this phase establishes no new scheduler or registered fanout gain.
A refreshed repository-source native three-generation fixpoint also passes,
with matching normalised compiler outputs and source identities.

The subsequent [registered rebaseline and routing investigation](results/runtime-rebaseline-2026-10-18/README.md)
archives 792 ordinary registered observations, 384 private routing observations
and 16 separate lock profiles. Registered baseline/candidate caller objects and
normalised executables match, so labelled timing differences establish no new
codegen gain. The routing diagnostic points to small ready queues and batch
hoarding: four-worker cold FP medians fall from 48.713 to 16.954 ms when all four
tasks reach separate workers, at 32 KiB extra process RSS. This is a private
three-repeat diagnostic, not an accepted scheduler change. Production thresholds
remain unchanged. Lock counts expose state-lock contention, but the observed
1,000 ns clock quantisation limits short hold-time interpretation. All ordinary
summaries report median and maximum RSS in KiB, with raw bytes retained.

Four subsequent [park-boundary publication trials](results/park-publication-2026-10-18/README.md)
are **not retained**. The bounded four-task candidate cuts ordinary numerical
medians by about 65% at four/ten workers, with 32 KiB extra process RSS, but
registered-task checks retain regressions above 5%. The record preserves all
3,414 ordinary executions, 80 zero-leak smokes, selected 15-pair confirmations,
source patches and KiB distributions. Production scheduling remains unchanged.
The next runtime investigation is batching arena page commits without changing
slot selection, committed-byte totals or failure progress.

The subsequent [arena commit batching checkpoint](results/arena-commit-batch-2026-10-18/README.md)
implements one commit per fresh contiguous refill span, with a one-slot fallback
on commit failure. One-worker registered spawnwarm improves by 6–9% across
1K/10K/100K tasks, confirmed on native and LLVM. Longer identical-file controls
investigate unstable multiworker cells; earlier >5% regressions do not repeat.
Numerical medians stay within 0.5%; no general fanout or memory gain is claimed.
The record retains 3,308 ordinary executions, KiB distributions, 201,744-case
native/LLVM differential checks, existing coroutine/arena suites and a fresh
native compiler fixpoint. Isolated installation, refreshed protection tests and
Linux execution remain follow-up gates.

The [lock-clock correction](results/lock-clock-2026-10-18/README.md) replaces the
Darwin diagnostic helper's microsecond-resolution clock with
`CLOCK_MONOTONIC_RAW`. On this host, reported resolution is 42 ns with observed
41/42 ns increments. Version 2 reports carry clock metadata; the parser retains
version 1 support. Four-thread 40K accounting, disabled silence and metadata
validation pass. This changes measurement granularity, not runtime throughput;
keep historical latency cohorts separate and continue to account for hook cost.

The arena batching [installation/protection follow-up](results/arena-commit-batch-validation-2026-10-18/README.md)
now passes an isolated compiler/tool/library installation, ASan, seventeen UBSan
checks, native/LLVM TSan controls and required race reports, plus stack mapping,
reuse and growth checks. The allocator differential harness also passes on both
backends under ASan and UBSan. Source and installed-toolchain guards match.
TSan disables arena stacks by design; mocked unit mappings do not prove OS
failure semantics, and Linux execution remains unverified.

Sixteen [refreshed metadata profiles](results/lock-profile-2026-10-18/README.md)
now use the raw clock at 42 ns reported resolution. Four-worker fanout still
records about 200K state acquisitions and 392K failed CAS attempts; spawnwarm
records about 300K state acquisitions. The counts guide further investigation,
while hook overhead, changed frames and clock cohorts prevent treating these
as ordinary throughput or a before/after lock-latency improvement.

The private [worker-start lock investigation](results/worker-start-locks-2026-10-18/README.md)
records a deterministic startup window on native and LLVM: a worker can execute
before the creator increments the worker count, causing count-based guards to
skip locks. A candidate using the already-published atomic-count mode passes
the probe and three focused safety suites. Its 3,848 ordinary measurements show
no established throughput gain; longer controls resolve initial >5% registered
regressions, but numerical peak RSS rises by 64–80 KiB for an unexplained reason.
The candidate remains unmerged pending memory investigation and broader checks.
Raw observations, source variants, KiB distributions and p95 timings are retained.

The [worker-start follow-up](results/worker-start-validation-2026-10-18/README.md)
retains the correctness fix and adds a permanent deterministic regression test:
21 native/LLVM startup, fixed-one and creation-failure checks pass, along with
72 expanded coroutine fixture/worker combinations. In 56 separate VM snapshots,
internal memory matches and the diagnostic RSS gap is accounted for by the
external-memory field. The original 64–80 KiB RSS cost remains recorded; these
new builds do not attribute the exact original pages or prove zero migrations.
No throughput or memory gain is claimed for the startup repair.

The subsequent [scope-pop lifetime repair](results/scope-pop-lifetime-2026-10-18/README.md)
advances the scope record's head before freeing a processed tracking block and
clears its tail/count before group wait. This keeps cancellation from following
freed blocks across a later suspension. Permanent native/LLVM extracted-function
checks pass, including old-behaviour negative controls and zero managed leaks.
Twenty static-runtime cancellation/detach/arena/migration runs and eight ASan
runs pass. This is a correctness repair; block reuse remains a private prototype
pending paired speed and KiB measurements against the repaired baseline.

The [scope block-reuse measurements](results/scope-block-measure-2026-10-18/README.md)
reject that private candidate after 1,154 ordinary executions, including
15-pair regression confirmations and identical-file controls. One-worker fanout
improves by 10–13%, but 100K registered spawnwarm regresses by roughly 10%/21%
at ten/four workers in confirmation. Numerical medians are essentially unchanged.
Peak RSS has no general saving: 100K spawnwarm medians rise by 80/128 KiB in those
confirmation cells. Fewer allocations alone do not establish faster execution.
Production retains the lifetime repair and its existing block allocation policy.

The lifetime repair's refreshed gate also passes a native three-generation
compiler fixpoint, isolated compiler/tool/library installation, installed ASan
controls, seventeen UBSan checks, native/LLVM TSan protected/racy controls and
both stack mapping/reuse/growth suites. Source and installed-toolchain guards
match, and the permanent lifetime test passes again with the installed compiler.
This adds protection coverage for the repair; Linux remains unverified.

The subsequent [caller-saved allocation trial](results/leaf-scratch-2026-10-18/README.md)
is not retained. It shrinks the integer kernel's frame by 32 bytes, but loses
preserved-source forwarding and adds a load inside the loop. Fifteen-pair
confirmation finds 28% slower integer work at every worker count, for only
16–32 KiB lower process RSS. A seven-repeat nine-workload check establishes no
general gain; 1,769 ordinary executions, assembly and KiB distributions are
retained. Production allocation remains unchanged.

The [programme/runtime global isolation repair](results/global-isolation-2026-10-18/README.md)
resolves the subsequent TODO correctness item. Native/LLVM shared/static
regressions, frozen-v1 compilation, the native three-generation fixpoint,
protection suites and isolated installation pass, including a final regression
with the installed compiler. This repair makes no performance claim. Work is
paused at the user's request; the root handover records the recovery state.
