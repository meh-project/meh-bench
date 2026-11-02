# Stable owning-local indexed stores

Frozen experimental source `182c3add`, based on accepted main `19ac655f`;
**promoted on main as `0b739604`**, cache v22. The [preceding accepted profile](../arm64-cpu-after-constructor-type-reuse-2026-10-22/README.md)
attributes 9.01% inclusive root CPU to the byte-copy helper. Its loop retains and
releases the destination per iteration. This candidate tests whether the existing
owning slot can protect that destination across stable index/value evaluation.

The [compiler patch](experiment.patch) adds 21/removes four lines in three files,
including ARM64 cache revision **v22** because generated output changes. It reuses
the accepted read proof: an integer-list local, the exact owning reference slot,
no borrowed-slot marker and a stable local integer index. Plain assignment only;
its RHS must be existing stable integer arithmetic/local/literal syntax, grouping,
or an indexed integer read satisfying the same ownership proof. Calls, globals,
fields, temporary/borrowed receivers, compounds, unsafe functions, managed values,
floating point and unsupported policy paths retain predecessor lowering.

Only temporary receiver protection is omitted when both proofs hold. Address
evaluation, destination bounds checking, RHS evaluation, normalisation and the
store keep their original order. Parameter/local cleanup stays unchanged. No
public/runtime ABI, storage-width or allocator-limit change is made. Sanitiser,
debug, size and stack/legacy restrictions inherit the existing local-allocation
gate. No interprocedural ownership summary or raw-library-copy bypass is added.

## Generated-code and policy verification

Fresh static second/third generations reach the normal Mach-O fixpoint. The
normal third-generation producer is SHA-256
`b66c4a150a9295a9aab2ee3e62906ddda7979d5b90956ed29b6e175e64613b70`.
The symbol-preserving first generation provides the actual changed helper for
inspection; the initial screen compiler alone cannot prove activation.

| Actual byte-copy helper | Accepted | Experimental |
| --- | ---: | ---: |
| Instructions | 108 | 103 |
| Loop instructions | 65 | 60 |
| Temporary retain/release call sites per iteration | 1 / 1 | 0 / 0 |
| Parameter-cleanup release sites | 2 | 2 |
| Bounds-failure sites | 2 | 2 |
| Fixed frame | 272 B | 272 B |

See [helper counts](copy-loop.tsv). These are static code observations, not a
measured throughput or memory benefit. Three-generation/inspection archive:
`804bb22d6907d80a0dff79767242bbe54849ef1a85f89a01187ec52c4fd21859`.

Nine consolidated builds cover accepted/candidate balanced, none, size and debug,
plus candidate LLVM-balanced. All positive semantic runs pass integer-width
boundaries, borrowed/call/deep/unsafe/compound/managed/float/bool fallbacks and
zero/negative loop counts. Entire none/size/debug images match under the existing
narrow UUID/signature/runtime-wrapper-key normalisation; its independent controls
pass. Eight balanced fallback functions preserve instruction sizes and lifetime/
bounds-call counts. See [policy identities](policy-identities.tsv) and
[fallback calls](fallback-calls.tsv).

Thirteen bounds cases per balanced backend/producer pass fatal status 134, empty
stdout and exact first diagnostics. Direct accepted/candidate retain destination
checking before RHS checking, including both-invalid operands. The original
cross-backend oracle exposed a **pre-existing ordering discrepancy**: LLVM checks
the source first in three doubly-invalid cases. An additional accepted-compiler
LLVM build has identical normalised output to the candidate's LLVM build, and
independently reproduces all three cases; see
[accepted LLVM witnesses](llvm-predecessor-order.tsv). This remains a separate
backend-consistency investigation. No compiler code was changed to accommodate it.

The original failure/partial results remain intact. Only pending LLVM cases are
resumed using explicit predecessor-backed expectations; all original source,
producer, controller, revision and clean-status closing guards pass. No nine-build
rerun or direct-case rerun is performed. No permanent fixture/entrypoint is added.
Complete controls archive, independently extracted per-file with size/SHA, full
consumption and closing-original checks:
`4058996960b056545be7d02b6f6fec6ab1a1416e157086edf3072e0b0a96e2c6`.

Seven inactive bootstrap intermediate working images are also retired only after
authenticated archive extraction and whole normalised Mach-O equality with their
retained normal third generations. Exact raw UUID/signature variants remain in
the archives; normal third-generation references, main unstripped producers and
the current unstripped first generation remain. Current profile recordings/XML
are likewise independently verified against archive `54cd8fb5…` before retirement;
all raw data remain restorable. No unique machine-code producer is discarded.

## Seven paired compiler builds

The frozen experimental input `182c3add` is compiled by accepted producer
`99e8ccd1…` and experimental producer `b66c4a15…`, with balanced/generic/neon,
full static libraries and one worker/shard. Builds run serially, alternating order,
with independent dependency-cache contents activated at the same cache/output
pathnames. Initial fresh dependency-cache observations are separate from warm
samples; these are not physical-cold measurements. All sixteen complete builds
pass frontend, per-builder normalised output repeatability, raw runtime-object
repeatability and source/tool/producer/revision/status closing guards. Both
distinct generated compilers also pass the existing coroutine-loop zero-leak
smoke check before warm measurements. Cross-producer code equality is not expected.

| Pair | Accepted seconds | Experimental seconds | Change |
| --- | ---: | ---: | ---: |
| 1 | 37.18 | 34.73 | −6.59% |
| 2 | 36.52 | 33.75 | −7.58% |
| 3 | 36.60 | 34.56 | −5.57% |
| 4 | 37.07 | 34.66 | −6.50% |
| 5 | 37.00 | 34.70 | −6.22% |
| 6 | 36.46 | 34.64 | −4.99% |
| 7 | 36.94 | 34.85 | −5.66% |

Paired median change **−6.2162%**, 95% paired bootstrap interval
**[−6.5896%, −5.5738%]**. Separate wall medians **36.94 → 34.66 seconds**;
user medians **33.17 → 30.95 seconds**. Median job RSS
**841,777,152 → 841,662,464 bytes** (−112 KiB, effectively unchanged).
These are job observations, not independent kernel root/tree or heap measurements.
Frozen-input compiler images are **8,889,536 → 8,873,024 bytes** (−16,512 bytes).
These sizes are distinct from the stage producers' own-path sizes.

Fresh dependency-cache builds are **48.55 / 45.92 seconds**, job RSS
**890,814,464 / 890,683,392 bytes**, recorded separately. No sample is discarded.
See [raw samples](compiler-samples.tsv), [individual pairs](compiler-pairs.tsv)
and [paired summary](compiler-paired-summary.tsv). The existing seven-pair harness
is authenticated against the preceding archive before adaptation; its existing
per-builder output policy is selected without changing the measured command.

Measurement archive:
`2aeac9fb83193a8a76bc6f405beb4477ee1ad934a14d2c6938ffaac9642bf99f`.
Independent size/SHA extraction, full consumption and closing originals precede
retirement of two completed caches, one exact duplicate output and two producer
hardlinks. Both distinct output images and useful canonical producers remain.
The earlier controls cache is likewise retired only after complete independent
archive verification; its programme images and logs remain. Subsequent programme,
resource/lifecycle and promotion gates pass as detailed below.

## Consolidated semantic families

Existing strings, indexed-list lifetime and signed/unsigned integer-sort families
are compiled together, retaining all named tests. Each of accepted native, LLVM
and experimental native passes **13 tests / 183 checks**; see
[individual role results](focused-results.tsv). This uses three programme builds
instead of six separate family builds, plus one fresh experimental compiler build.
The compiler also passes the frontend fixture. All source/fixture/producer/
controller/revision/status closing guards pass.

One new three-row table in the existing indexed-list fixture covers packed-byte
same-list, forward-overlapping and backward-overlapping stores with literal
independent expectations. Accepted native and LLVM pass before the candidate is
built. Those independently useful test rows are committed on main as `923e6c0e`;
compiler source on main remains the accepted v21 implementation. Existing receiver
replacement during index/RHS evaluation and all integer-width/sort cases remain.
No permanent test entrypoint is added.

Initial experimental unstripped compiler SHA-256:
`adeecab56e01f289d066ddb8f3e90e1bbd5c8e8dd0b7fc4ed83ec9fe3eb62f95`.
It is built by the accepted constructor-reuse producer, so its own library code
does not yet prove that the new generator removes the hot loop's temporary calls.
Three-generation verification and direct inspection of generated helper code
follow before performance measurements.

Focused archive SHA-256
`e1d4d935313901ab6d6e9765bbff6279e7a5abc08aa557f88132391f7471a90e`.
Independent per-file size/SHA extraction, full consumption and closing-original
checks precede retirement of one completed cache. Compiler, fixture copies,
controller/input/source guards and all role outputs remain. Local retention only.

## Storage and acceptance sequence

Derived XML and then native working recordings from the completed accepted CPU
profile are independently re-extracted from its authenticated archive and checked
per-file before retirement. Complete archives, analyses, tools and compilers remain;
restore original members before replaying old readers. The completed constructor
checkout is likewise independently archived/verified before ordinary Git worktree
removal; its branch, sparse patterns, commit and canonical compilers remain. See
[checkout restoration metadata](completed-checkouts.tsv). This keeps the strict
3 GB work-folder limit and 300 MB ordinary-build reserve.

Three static generations pass with fresh cache contents at one active pathname.
The tested candidate is stage zero; only the first generated compiler retains
symbols for helper inspection, and normal second/third generations reach the
existing fixpoint. Policy/fallback and bounds-failure controls also pass as detailed
below. Allocation/frame and coroutine/gzip lifecycle gates, all thirteen workload
measurements, paired compiler costs and separate memory/section/frame observations
are required before acceptance and subsequently pass. The throughput result is
reported separately; no meaningful RAM saving is established.

Future amd64 can apply the same stable-owner store principle after independent
ABI/register/normalisation validation. Epilogue text rewriting remains a separate
experiment; LLVM-specific work and architecture-module integration are deferred.

## Thirteen-workload results

All **39 fresh semantic builds** pass: thirteen authenticated existing fixtures
on accepted direct, experimental direct and matching LLVM, with one stdlib/CPU/
flag policy and fixed active cache/output paths. Three role caches are shared
across fixtures, avoiding 39 retained caches. Source, fixture, producer, tool and
revision guards close. All **273 timed batches / 1,365 executions** pass exact
stdout, empty stderr and child statuses. Seven samples rotate backend order,
with five executions per sample; no concurrent builds or profiling.

| Workload | Accepted seconds | Experimental seconds | LLVM seconds | Paired change |
| --- | ---: | ---: | ---: | ---: |
| aggregate_calls | 0.231143 | 0.231015 | 0.355930 | -0.10% |
| float_math | 0.067829 | 0.067417 | 0.108186 | -0.93% |
| hot_loop | 0.104982 | 0.104835 | 0.136460 | -0.10% |
| interface_dispatch | 0.078245 | 0.078248 | 0.181491 | +0.42% |
| numeric_arrays | 0.046390 | 0.046564 | 0.103806 | +0.99% |
| numeric_calls | 0.129314 | 0.129580 | 0.176181 | +0.12% |
| numeric_maps | 0.007350 | 0.007260 | 0.237055 | -0.79% |
| ownership_allocations | 0.088454 | 0.088428 | 0.138554 | +0.97% |
| parse_records | 0.040243 | 0.039784 | 0.224910 | -0.12% |
| register_pressure | 0.031089 | 0.030790 | 0.037072 | -0.82% |
| string_scan | 0.033035 | 0.032869 | 0.034967 | -1.17% |
| syntax_tool | 0.094740 | 0.095204 | 0.177760 | +0.49% |
| width_branches | 0.088775 | 0.088977 | 0.136719 | +0.38% |

**Every one of the thirteen images is identical** to the accepted counterpart
under the previously controlled UUID/signature/exact runtime-wrapper-key
normalisation, with unchanged executable sizes. Accordingly, these small timing
fluctuations are not attributed to code-generation improvements or regressions.
See [builds](programme-builds.tsv), [raw timings](programme-timings.tsv),
[individual paired intervals and RSS](programme-paired-summary.tsv) and
[image identities](programme-identities.tsv). LLVM observations are matching
reference timings, not an optimisation to the LLVM backend.

Every apparent slowdown is retained separately: interface dispatch +0.4243%,
numeric arrays +0.9889%, numeric calls +0.1164%, ownership allocations +0.9695%,
formatter +0.4885%, width branches +0.3760%. Only numeric calls has a positive
seven-sample interval: [+0.0410%, +2.0518%]. Its independent **fifteen-pair**
confirmation reuses the three validated images without rebuilding. The resulting
paired change is **+0.0640%**, interval **[−0.1620%, +0.8980%]**: the initial
regression is not confirmed. Preserve both cohorts separately; do not pool,
discard or claim the small negative observations as benefits. Other positive
intervals include zero, and all image comparisons prove unchanged code/data.
The sub-1% unresolved timing differences do not establish a compiler trade-off.
See [confirmation samples](numeric-calls-confirmation-timings.tsv) and
[summary](numeric-calls-confirmation-summary.tsv).

The corpus does not activate the changed store lowering in its retained code.
To verify that the existing bounds/width controls exercise it, inspect their
already-built `copyStores` functions with the existing helper loop/frame checker.
The accepted/experimental probes show **108 → 103 instructions, 65 → 60 loop
instructions, 1/1 → 0/0 temporary retain/release sites**, retaining two parameter
cleanups, two bounds sites and the same 272-byte frame. Input images match their
authenticated semantic-control archive. This proves the error-order controls run
the changed path; no new compilation or semantic rerun is needed. See
[probe activation](store-probe-activation.tsv). The full compiler benchmark is
the measured workload exercising the changed helper; no general programme-runtime
speedup is claimed.

Programme archive:
`01beb487a352b4442b97fdaeff858414df93a73a097e647d3286d1316468b7dc`.
Independent per-file size/SHA extraction, complete consumption and closing originals
precede retirement of three completed role caches and derived normalisation
copies. All 39 executables, raw samples, disassemblies, loaded-section reports,
controllers and closing guards remain. Probe-inspection archive:
`44e0411124d9ff0a96425cf461bdcd09d2cf48d5c6c17c093cfcb690410569d8`,
likewise independently verified, with no payload retirement.

Five further inactive bootstrap intermediates are archived and proven wholly
equivalent after the established Mach-O normalisation before retirement; see
[restore metadata](retired-bootstrap-intermediates.tsv). All canonical third
generations and main unstripped producers remain. Subsequent resource-controller
runs cover separate root/footprint/tree memory, phases, allocation/frame, stack
migration, gzip and cancellation as detailed below.

## Resource and lifecycle acceptance

Separate fresh/warm kernel diagnostics and the existing correctness pipeline
pass with the frozen experimental source and immediate accepted predecessor.
Observer controls are authenticated against the preceding archive and rerun:
64 MiB allocation pulse, exclusion of a 128 MiB child from root measurements,
status propagation, teardown and invalid-command cases. Four native records pass
PID/status/sample-count, monotonic peak/footprint, sample-coverage and root/wait4
agreement checks. Periodic process-tree controls pass separately.

| Kernel root memory | Accepted bytes | Experimental bytes |
| --- | ---: | ---: |
| Fresh resident peak | 890,830,848 | 890,699,776 |
| Fresh maximum physical footprint | 882,967,512 | 882,836,416 |
| Warm resident peak | 841,760,768 | 841,678,848 |
| Warm maximum physical footprint | 834,323,392 | 834,241,424 |

These small differences are effectively unchanged memory, not a substantive RAM
saving. Sampled process-tree maxima are 978,780,160 / 973,291,520 bytes and remain
missable periodic observations, not evidence of that much memory saved. Heap
bytes/allocation volumes remain unavailable. See [kernel records](compiler-kernel-memory.tsv)
and [separate process/section observations](compiler-resources.tsv).

Frozen-input compiler files remain **8,889,536 → 8,873,024 bytes**; summed loaded
sections are **8,656,985 → 8,653,529 bytes** (−3,456). File bytes and section bytes
are separate measures. The actual copy helper and activated bounds probe retain
their 272-byte entry frames. The [phase/RSS table](compiler-phase-memory.tsv)
checks root identity, clock offsets, pairing and sample conservation, distinguishing
mehkfile evaluation from compiler analysis. Analysis remains about 471 MB,
reachability about 685 MB, function emission about 749 MB and joining about
794 MB sampled RSS; this does not prove removable live heap. Phase times belong
to the separate observed runs and do not replace the seven throughput pairs.

Fresh existing allocation and machine/frame unit families pass on direct and
LLVM. Both backends pass debug/none/aggressive stack migration with calls, deep
stack growth and one/four-worker cases. Gzip passes 14,504 guarded output/history
cases in native, LLVM and native-coroutine configurations, with zero leaked
objects. Cancellation waiters and scoped owners pass direct/LLVM under one and
four workers with 1,280-byte arenas. Original source/fixture/tool/producer closing
guards pass. Stack-migration temporary directories are confirmed removed by their
existing controllers. No permanent test or fixture is added.

Resource archive:
`2692148f24e0082c7d6b71d8dcc8f8cf6a14d917d4ee6889de03a6e60c421b43`.
Independent extraction checks every file's size/SHA, full stream consumption and
closing originals before four completed caches and one exact duplicate final
profile output are retired. Both distinct profile outputs and all canonical
normal/unstripped producers remain. Restoration metadata for twelve inactive
bootstrap intermediates, four duplicate profile images, one completed object and
twelve derived normalisation copies is included; see
[retired working files](resource-headroom-retired.tsv). Compiler images require
whole normalised Mach-O equality with retained canonicals as well as exact archive
verification before retirement. Complete raw archives remain. The resource
pipeline starts with 350 MB reserve and stays below the strict 3 GB work-folder
limit.

Correctness, throughput, programme and resource gates support promotion of
the bounded store change. A fresh normal-policy main build, frontend and existing
consolidated family check pass before source commit `0b739604`. No public/runtime ABI,
compact storage, floating-point, allocator limit or unsupported-policy change is
included.

## Promotion and next profile

Main's three compiler files exactly match frozen `182c3add`; the alias test table
is already on main, so the source promotion adds 21/removes four lines without
reapplying it. A fresh normal-policy build uses runtime auto (option omitted),
O2/balanced, generic/neon, static libraries, one worker/shard and retained symbols.
It passes the frontend and one existing consolidated 13-test/183-check build.

The initial promotion controller incorrectly expects a leak-report line from
`mehc test`: its generated runner explicitly calls `exit(failures)`, bypassing
the telemetry shutdown. Preserve that failed oracle and all successful build/test
results. A separate resume verifies the actual runner policy and runs the
authenticated already-built standalone store probe with opt-in leak reporting;
it reports zero leaked objects. No compiler source change or successful build/
family rerun is required. Original and resume source/fixture/tool/producer/revision/
status guards close before committing. The family is a semantic check, not a
leak-check observation.

Fresh normal symbol-preserving main producer: **9,634,048 bytes**, SHA-256
`b2abe858965bcc75a72a53d6e9f70e345ad96553a08a89c424e304d48107a6c6`.
Normal third generation remains
`b66c4a150a9295a9aab2ee3e62906ddda7979d5b90956ed29b6e175e64613b70`.
Own-source main/unstripped and normal-stage sizes differ by +96/+16 bytes from
their preceding own builds; their inputs/pathnames differ, so these are distinct
observations from the −16,512-byte frozen-input emitter comparison. Root and
installed compilers are untouched.

Promotion archive:
`438f21f754f71db357bd733c25f3996865326290f61c12a3e41647824ba5f10f`.
Independent size/SHA extraction, full consumption and closing originals precede
retirement of one completed cache. Fresh producer, controls and original failure
remain. Subsequently, 39 derived programme-disassembly working exports are
independently re-extracted from programme archive `01beb487…` and checked before
retirement; exact raw listings remain archived and all 39 executable images remain
directly available. This restores 350 MB headroom for the next accepted CPU profile
without retiring any compiler producer.
