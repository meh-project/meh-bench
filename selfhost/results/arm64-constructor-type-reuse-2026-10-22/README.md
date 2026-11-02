# Local constructor type-query reuse

Validated source `ee34439b`, based on main `d0f05c49`, is **promoted to main**
after the correctness, output, cost, resource/lifecycle and fresh-main gates below.
The [fresh profile](../arm64-cpu-after-register-identity-2026-10-22/README.md)
attributes 5.79% of root CPU to two repeated constructor type predicates. This
experiment resolves a fresh declared type once within each constructor path and
reuses it for predicates/returns. It introduces no cross-query cache, resolution
reordering, object-layout or public/runtime ABI change. The
[source patch](experiment.patch) is six added/four removed lines in one function.

## Initial correctness evidence

One temporary oracle extracts the actual predecessor/candidate constructor
blocks and unchanged declared-type, synchronisation, type-key and descriptor
definitions. Minimal state records supply the maps read by those helpers.
Native ARM64 and LLVM each pass 960 batched lookup contexts spanning built-ins,
qualified/unqualified classes, interfaces, suffix fallbacks, disabled class
entries, list/map/channel/function/tuple spellings, optional/shared qualifiers,
missing names and extra annotations. Independent expectations cover mutex,
waitgroup, buffer, class resolution and qualifiers. Descriptor mutation followed
by another query verifies freshness; intervening state insertion verifies that
later queries observe new definitions. Reusing both images with leak reporting
produces zero leaked objects. No permanent test entrypoint is added.

A fresh isolated full-runtime unstripped compiler builds successfully and passes
the frontend fixture. Existing qualified/flat class constructor checks, native/
LLVM machine effects and stack forwarding, and native/LLVM local allocation
families pass. All original source/producer/controller/revision/status guards
close. Compiler SHA-256
`2c90b606c4c1c8d0c9539bf6a6d9bae8dfb8750ca923662da1615a02f21dca77`.

The first constructor harness attempt uses its default dynamic-library policy
and fails because the isolated producer directory has no matching shared
libraries. Preserve its original output; an explicit static-library wrapper then
runs the unchanged harness with the already-built compiler. This is a harness
configuration correction, not an excluded compiler regression. Both original
and resume controllers and inputs remain in the evidence archive.

Initial archive: 81 payload files plus two manifests, SHA-256
`9844ec833b980990c27d5e013797d3ed669a1dda6e0846f0d3be750c8463c2b3`.
Independent extraction verifies each size/SHA, complete stream consumption and
closing originals before retiring only the completed oracle/screen caches.
Compiler/oracle images remain under
`.bench-work/evidence/arm64-constructor-type-reuse`. Local retention only.

## Storage and remaining gates

The preceding CPU recording's two derived XML exports are independently extracted
from its authenticated archive and checked against closing originals before
retirement. Native recordings, analysis tables, controls and archive remain;
restore XML members before replaying readers. Three completed string-search,
register and member-resolution checkouts are likewise archived/verified before
ordinary Git worktree removal; their branches, commits, sparse patterns and
canonical compilers remain. See the
[restore inventory](completed-checkouts.tsv). Main's files are unaffected.

Later profiling preparation retires three more completed checkouts (local-list
reads, prefix and suffix), using the same independent extraction/closing checks.
The inventory records all six. Future replay must restore original source roots
and sparse patterns; retained fixtures, compiler producers and profiler tools are
outside those checkout roots.

To retain 350 MB profiling reserve, independently re-extract six older CPU
recording packages from authenticated archives. Exact inventories, per-file
size/SHA, full consumption and closing originals all pass before their working
copies are retired. See the [recording restore inventory](retired-profile-recordings.tsv).
Complete archives, analyses, controls and unique compilers remain, as does the
latest post-register native recording. The first stdin-list extraction attempt
stops before cleanup; the existing file-list extraction interface then passes.
This is storage retention, with no measurement rerun or lost archived payload.

Three fresh static generic/neon self-host generations pass: fresh stage caches
use the same active pathname, with one worker/shard and normal runtime policy.
Both first/second and second/third images match under the existing Mach-O
normaliser. Frontend and closing source/producer/controller/revision guards pass.
Stage times 49/50/48 seconds are diagnostic observations, not paired gain evidence.
Canonical third-stage producer SHA-256:
`99e8ccd15a4c98f60756bb5e3a2797e5bd6c758dbba9419843f2d402ae6cd06a`.

Self-host archive: 44 payload files plus two manifests, SHA-256
`dcf5dfa22be552923230b7a7f2186342fb1b5d20bebfe90ecb9ddc5f031ca5bb`.
Independent per-file extraction and closing checks precede retirement of three
completed stage caches. None of the first/second images is raw-identical to the
third, so all three remain. Restore archived caches for historical guards.

All thirteen prepared programme images now match the immediate predecessor under
the existing narrow signature/UUID/runtime-source-path normaliser. Input fixtures,
predecessor images and normaliser controls are authenticated against retained
archives. All 39 predecessor/candidate/reused-LLVM semantic executions pass;
stdlib/scripts/LLVM-relevant source identity and closing guards pass. See
[individual workload sizes and outcomes](programme-results.tsv). The only source
delta from the immediate predecessor is the constructor typing function. No
redundant programme-runtime timing cohort is added for identical images.

Programme archive: 293 payload files plus two manifests, SHA-256
`4641ba891cc8bb8ae97edc90b31cd40a61f24e96cca48208ad6ef342c96e57af`.
Independent extraction/closing checks precede retirement of one completed cache
and 78 derived normalisation copies. All thirteen executables and semantic outputs
remain; restore archived paths before replaying guards.

Immediate-predecessor compiler timing and separate resource/lifecycle measurements
remain acceptance gates. Seven alternating compiler pairs use authenticated
existing comparison logic, the same frozen compiler/stdlib input, normal-policy
producers, generic/neon/balanced/full-static workload, one worker/shard and a fixed
active cache/output/TMPDIR pathname. Separate initial fresh-cache observations
are not physical cold measurements. All normalised outputs and runtime-object
repeatability must match. No concurrent tests/builds/profiling accompany timing.
Two setup attempts stop at initial tool hashing before any build/sample: the
minimal sparse checkout omitted the existing `medians.awk` helper, and an
unsupported Git option initially prevented its addition. Both preflight outputs
remain preserved. The supported sparse command succeeds, the helper matches main
byte-for-byte and clean source status is verified before the actual cohort starts.
No timing samples are excluded by these corrections.

The completed measurement archive contains raw observations, both setup failures,
controllers and identities. SHA-256:
`7a2f6fb10707379a785c81a45f832e5dbc70eede2f7c045f8507ce0bd4139dce`.
Independent per-file extraction and closing checks precede retirement of two
completed caches and exact output/producer duplicates. The first archive uses
BSD tar hardlink records for repeated producer aliases and fails stream
verification before cleanup. GNU tar `--hard-dereference` creates the replacement;
independent BSD tar extraction verifies every payload. The unusable first archive
is retired only after replacement verification; its digest/controller/log remain.
Restore archived paths for historical guards. Local retention only.
Seven pairs now pass all output/runtime-object/frontend and closing identity
guards. The paired median is **1.9629% less build time**, with the existing seeded
10,000-resample interval **0.5313–5.3127% less**. Separate wall medians are
37.64/36.82 seconds; median job RSS is 841,728,000/841,777,152 bytes (+48 KiB,
effectively unchanged). Every generated compiler is 8,889,472 bytes. Initial
fresh-cache observations are 48.29/48.32 seconds and 890,634,240/890,667,008-byte
job RSS, kept separate from warm observations. No physical-cold claim is made.

| Pair | Baseline seconds | Candidate seconds | Change |
| --- | ---: | ---: | ---: |
| 1 | 37.64 | 37.44 | −0.53% |
| 2 | 37.26 | 36.82 | −1.18% |
| 3 | 39.70 | 37.23 | −6.22% |
| 4 | 38.21 | 36.18 | −5.31% |
| 5 | 37.20 | 37.62 | +1.13% |
| 6 | 37.74 | 36.38 | −3.60% |
| 7 | 37.19 | 36.46 | −1.96% |

The slower fifth observation is retained. See [raw samples](compiler-samples.tsv),
[individual pairs](compiler-pairs.tsv) and [paired summary](compiler-paired-summary.tsv).
Separate calibrated kernel-root/footprint, sampled-tree, phase, section/frame and
lifecycle checks remain before promotion. No RAM reduction is established.
[Actual helper disassembly](constructor-frame.tsv) shows the fixed entry frame
growing 1,232 → 1,248 bytes (+16), with instruction text shrinking
28,728 → 28,628 bytes (−100, 7,182 → 7,157 instructions). Same full-runtime
generic/neon/balanced static diagnostic policy; aligned entry/restoration and
input identities pass. These are compiler-local costs, not programme frames or
whole-compiler peak-stack measurements.
Preserve cache v21 only if output equivalence holds. Keep generic ARM64,
debug/sanitiser/size fallbacks, floating-point lowering and allocator limits.
Future amd64 can reuse the local-query principle with its own validation.

## Resource and lifecycle acceptance gates

All separate resource and lifecycle gates now pass. Fresh kernel root RSS is
890,650,624/890,667,008 bytes (+16 KiB); physical footprint is 882,787,264 bytes
for both roles. Warm root RSS is 841,728,000/841,793,536 bytes (+64 KiB), with
footprints 834,323,392/834,339,752 bytes. There is no meaningful RAM change.
All four records pass monotonicity, PID, coverage, sample-count, exit-status and
native wait4 agreement checks. Fresh pulse/child-exclusion/status/teardown controls
and the periodic subtree observer controls pass. See
[kernel records](native-memory-summary.tsv) and [separate sampled observations](resource-summary.tsv).
Periodic tree peaks are 1,009,664,000/976,044,032 bytes, single missable observations
which do not establish a memory saving. Heap bytes/allocation volume are unavailable.

Both full-runtime workload images are 8,889,472 bytes with 8,655,806 loaded-section
bytes. Source preparation, analysis, reachability, validation and direct emission
remain separate from external assembler/linker costs in the
[baseline](baseline-phases.txt) and [candidate](candidate-phases.txt) diagnostic
traces; their durations are not throughput samples. Direct emission is
16.904/17.070 seconds and assembly 6.451/6.441 seconds in these individual runs.

[Memory by sampled phase](phase-memory.tsv) aligns each periodic RSS observation
with its absolute timestamp and the innermost active recorded phase. Root PID/RSS,
clock-offset consistency, phase pairing and sample conservation checks pass.
In the candidate, sampled source-loading/analysis RSS reaches about 471 MB,
reachability 685 MB, function emission 748 MB and assembly joining 794 MB.
These locate retained growth without proving redundant allocations. Periodic
samples miss the higher transient kernel peak; do not substitute them for it.

Same-source allocation/frame results are reused with their original guards.
Fresh native/LLVM debug/none/aggressive stack-migration checks, three guarded gzip
configurations (14,504 cases each), and cancellation/waiter/scoped-owner checks
under one/four workers with a 1,280-byte arena all pass. No new permanent fixture
or controller is added. Resource archive SHA-256
`743b5bc31da79f4a2997f48d9fa566c63e33bbd6d160aca514ba9808f1a67e88`:
independent full per-file extraction/closing checks precede retirement of four
completed caches and two exact output duplicates. Unique compilers, canonical
outputs, raw measurements, controls and archived restoration metadata remain.

The user accepts the modest measured gain. Exact validated source is freshly
built on main using normal static self-host policy (runtime `auto`, `-O2`,
generic/neon, one worker/shard), retaining symbols for the next CPU profile.
Frontend and one fresh native build/execution of the authenticated existing
960-context constructor oracle pass, including zero-leak reporting. No redundant
LLVM rebuild is needed after exact source equivalence and the earlier LLVM gates.
Source/tool/builder/input/revision/status closing checks pass. Root and installed
compiler binaries are untouched. Cache v21, compact fields, allocator limits,
floating-point lowering and public/runtime ABI are unchanged.

Fresh normal-policy unstripped compiler: 9,633,952 bytes, SHA-256
`02df24dfbfb8332b7276bdb482385c7f23d522bb6a763b4eb029fc6ef8a6c251`.
File size matches the preceding normal-policy unstripped producer; do not compare
it directly with older full-runtime diagnostic variants. Refresh calibrated CPU
attribution with this producer before choosing further speed/memory targets.

Fresh-main archive SHA-256:
`709ff6cd60cfafb359d2185995b4c4a43db49f8cbbe1e5e029674aa50bb44ad7`.
Independent per-file extraction/closing checks pass before retiring its completed
cache. The symbol-preserving compiler, smoke oracle and all original build guards
remain. Later [recording retention](retired-remaining-profile-recordings.tsv)
verifies and retires the remaining six older working recordings, including the
post-register capture, to recover 350 MB reserve. All are restorable from their
authenticated complete archives; analyses, tools and useful compilers remain.
The new post-promotion CPU profile records the next baseline.
