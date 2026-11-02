# ARM64 literal single-bit branch experiment

Experimental; not promoted to main. This extends the measured zero-branch
predecessor with TBZ/TBNZ for integer equality/inequality against zero of an AND
with a literal single-bit mask. The backend cache revision is v16. No compiler
throughput, runtime, memory or whole-programme size benefit is established.

Either mask operand order and either comparison operand order are supported.
Only the other operand is evaluated, once, through existing integer lowering.
Signed and unsigned 8/16/32/64-bit operands retain their normal conversions.
The valid signed minimum literal and raw unsigned bit-63 literal are supported;
zero, dynamic and multi-bit masks retain existing lowering. Floating point,
checked arithmetic, debug, size policy and legacy-pipeline behaviour are retained.
No allocator limits, object storage or public/runtime ABI changes are included.

A bit-test conditional reaches an adjacent label, followed by an unconditional
branch to the original false target. This preserves the old zero-branch reach
without imposing the much shorter TBZ/TBNZ range on existing programmes. Future
amd64 selection should likewise separate mask legality from branch displacement
and layout; ARM64 branch sequences are not an amd64 encoding recipe.

Completed checks:

- A fresh static candidate build with source, producer, tool and revision guards.
- The existing scalar local-cache family on direct and LLVM backends, retaining
  allocation/frame checks and extending its shared truth-table inputs for all
  eight integer widths, high bits, operand orders, effects and fallbacks.
- Nine object policy controls: predecessor, balanced, size, none, debug, undefined
  sanitiser, debug info, Cortex-A76 and legacy. A76 evidence is assembly only.
- Two generated temporary large functions, executed on predecessor, candidate and
  LLVM. Each direct function has over 27,000 instructions, exceeding the existing
  8,192-operation allocator limit. The candidate conditional displacement is
  eight bytes, with a following 108,008-byte branch. The predecessor uses a
  108,008-byte CBZ/CBNZ. Actual linker-input objects, assembly and maps are retained.
- Before/after source/compiler/tool/revision/status checks and extracted archive
  checksums pass. The archive contains 236 evidence files plus its inner manifest;
  compiler/programme payloads are represented by individual sizes and hashes.

Test inventory: no permanent fixture or test entrypoint was added. The scalar
family still uses three compiler calls: direct and LLVM semantics, then the
existing object check. Width cases share one input table. Nine policy objects
reuse that same fixture. The temporary range stress captures objects during its
three executable builds, avoiding extra object-only compilations.

The range driver initially failed before compiling because Apple Bash 3.2 treats
an empty array as unset with nounset. Its corrected driver then completed both
direct builds before the LLVM command failed on an unsupported --backend flag.
The correction uses MEH_BACKEND=llvm. Existing direct results were retained after
input/compiler/source checksum verification; only the missing LLVM build ran.
These are harness errors, not compiler regressions or timed samples. The archive
retains the original driver, original input manifest and resume checks. The
unsupported-option output was captured in the tool transcript, then its log was
replaced by the successful LLVM retry; it is reproduced in harness-corrections.txt.

Programme measurements and separate profiling remain required. Compare
with the immediate zero-branch predecessor, retaining original baseline and LLVM
references. Confirm suspected regressions with fifteen pairs and keep every
workload result separate. This checkpoint does not authorise release promotion.

## Three-generation verification

Three fresh static generations pass with a consistent active cache pathname and
fresh cache contents for each generation. The normalised second and third
executables are identical. All source/compiler/tool/revision/status checks pass.
The 101/100/100-second observations are correctness-gate observations, not a
controlled throughput comparison. The 25-file self-host archive was extracted
and its individual checksums verified; three omitted executables retain their
individual sizes and hashes. Measurements remain required; the selection source
remains isolated from main.

## Broader correctness verification

All thirteen affected families pass with the fresh self-hosted third compiler:
branch/loop/cache semantics, machine allocation/frame policies, undefined and
address sanitisers, shared C ABI on both backends, interface/record ABI, closure
adapters, profile callbacks, coroutine calls, coroutine scopes, stack migration
and cancellation, and gzip on both core backends with one shared helper matrix.
The undefined-sanitiser controls include all expected status-134 overflow traps;
coroutine controls cover one and four workers. Closing source, tool, library,
complete input inventory, revision and status checks all pass.

The 44-file wider evidence archive was extracted and every checksum verified.
No new test or fixture was added for this broader run. Inventory review confirms
that the repeated match-length and insertion log lines correspond to separate
native and LLVM compilations in their existing helper scripts. The outer gzip
driver invokes each helper matrix once, retaining the earlier consolidation
from 34 to 22 compiler calls for two core backends. Those backend controls cover
different lowering paths and should remain. Performance acceptance is pending.

## Seven paired compiler builds

All sixteen observations and closing source/compiler/tool/library/revision/status
checks pass. Seven alternating warm pairs compare the actual zero-branch v15
third-generation producer with the single-bit v16 third-generation producer on
one frozen main input and stdlib. CPU selection is generic through the verified
shared CLI default; the harness does not pass an explicit CPU flag. Other flags
are balanced, neon, full static runtime and stdlib, and force rebuilding. The host
is Apple M1 Max. Active cache and output pathnames are fixed, dependency contents
are separate by producer, filesystem caches are retained, and tracing, allocator
counters and process-tree sampling are disabled. No other builds/tests ran.

| Pair | First producer | Predecessor seconds | Candidate seconds |
| --- | --- | ---: | ---: |
| 1 | predecessor | 88.15 | 87.77 |
| 2 | candidate | 88.65 | 88.23 |
| 3 | predecessor | 88.48 | 87.92 |
| 4 | candidate | 88.18 | 87.78 |
| 5 | predecessor | 87.96 | 87.64 |
| 6 | candidate | 87.76 | 87.85 |
| 7 | predecessor | 87.96 | 88.20 |

The paired median change is -0.431083381%, with a 10,000-resample paired-median
95% bootstrap interval [-0.473773266%, +0.102552416%]. The interval includes zero;
this is inconclusive, not a demonstrated compilation gain or regression. The
unpaired medians are 88.15/87.85 seconds. The independent fifteen-pair extension below further examines this small comparison;
its observations remain separate.

Initial dependency-cache observations are 99.30/99.32 seconds, job peak RSS
972,292,096/972,390,400 bytes. These are separate from the warm cohort and are not
physical cold-cache measurements. Warm median job RSS is
925,073,408/925,122,560 bytes (+49,152 bytes), not root/tree residency, live stack
or heap usage. No practical RAM change is established. Every generated compiler
has file size 11,580,832 bytes; equal file size does not establish byte or section
identity, and this static test is not a distributed dynamic-binary bloat fix.

Each sample's compiler type-checks the reachability fixture, matches its producer's
initial normalised image, and validates runtime objects/archives. Each distinct
initial image additionally builds and executes the coroutine loop smoke fixture
(two workers, arena, leak check). Warm samples reuse that demonstrated image
through content checks; they do not repeat its smoke compilation. The archive
contains 213 evidence files, verified after extraction, and all sixteen raw rows;
initial observations are neither pooled nor discarded.

The [multiply-selection source review](multiply-selection-review.txt) records
future operand-order, immediate-address and scratch-register constraints, plus
an existing object-wide factor oracle to replace with a scoped check in the same
three-build family. It distinguishes pre-existing raw local-load limits from
new regression claims and records corresponding future amd64 legality ideas.
These are read-only findings, not implemented or validated multiply changes.
The compiler source remains experimental, with programme runtime/size/RSS and
separate phase/root/tree profiles still required before any promotion.

## Independent fifteen-pair compiler confirmation

All thirty-two observations and closing source/compiler/tool/library/revision/
status checks pass. This is an independent cohort with the same producers and
frozen compiler input, cache/output pathname policy, generic CPU default,
balanced/neon/full-static flags and host. Its paths and dependency-cache contents
are fresh for this cohort. The seven-pair observations are retained separately,
with no pooling or discarded samples.

| Pair | First producer | Predecessor seconds | Candidate seconds |
| --- | --- | ---: | ---: |
| 1 | predecessor | 88.07 | 87.84 |
| 2 | candidate | 88.13 | 88.06 |
| 3 | predecessor | 88.23 | 87.89 |
| 4 | candidate | 87.96 | 87.89 |
| 5 | predecessor | 88.06 | 88.02 |
| 6 | candidate | 87.79 | 87.93 |
| 7 | predecessor | 88.02 | 87.97 |
| 8 | candidate | 88.06 | 87.89 |
| 9 | predecessor | 88.07 | 88.04 |
| 10 | candidate | 88.15 | 87.94 |
| 11 | predecessor | 87.70 | 87.97 |
| 12 | candidate | 87.95 | 87.99 |
| 13 | predecessor | 88.01 | 88.76 |
| 14 | candidate | 88.17 | 88.11 |
| 15 | predecessor | 87.92 | 88.01 |

The paired median change is -0.056805272%, with a 10,000-resample 95% bootstrap
interval [-0.079581628%, +0.045480387%]. Unpaired medians are 88.06/87.97 seconds.
The interval includes zero: this does not establish a compilation gain or
slowdown, and is not proof of strict equivalence. The 88.76-second candidate
observation in pair thirteen remains included. Initial dependency-cache
observations are 99.32/99.10 seconds with job peak RSS
972,275,712/972,390,400 bytes, separate from the warm cohort.

Warm median job RSS is 925,089,792/925,138,944 bytes (+49,152 bytes), not a
demonstrated practical RAM change or a root/tree/heap measurement. All generated
compiler files are 11,580,832 bytes, with byte/section identity still unclaimed.
The 357-file archive was extracted and every checksum verified, including the
exact thirty-two-row sample inventory and order. This remains an experimental
selection; programme runtime/size/RSS and separate profiles are still pending.

Source review identified a remaining focused coverage gap: masks beyond narrow
operand widths, explicit unsigned widening before the AND, and narrowing after
the AND. Add these to the existing scalar fixture/table and scoped object checks,
keeping its three compiler calls. The completed cohorts and their input
manifests remain immutable; test-only validation must prove the compiler core
and actual third-generation producer unchanged.

The retained source review also identifies an unimplemented cache candidate:
integer LLVM types currently construct a string lookup key before returning the
invariant i64 spelling. A primitive-only bypass through the existing resolver
could avoid that work without freezing mutable interface metadata or changing
floating lowering. Actual query frequency, phase costs and exact generated-IR
equivalence are required before choosing or accepting it. The same frontend
serves future amd64 LLVM builds; this is a compiler-work hypothesis, not an
instruction optimisation already delegated to llvm-opt or a measured benefit.

## Completed width/conversion coverage extension

The existing scalar family now covers masks above signed 8/16/32-bit argument
widths, explicit unsigned widening before the AND, and narrowing after the AND.
Its eleven input rows are shared with the existing zero/mask tables. The scoped
object checks include bits 8/16/32 in the new width function and reject bit-test
selection across the narrowing conversion. Both direct and LLVM semantics pass,
along with the original cached-home/frame/effect/fallback controls.

Only the existing fixture and its controller changed. A frontend preflight
accepted the new source (the original unused seed warning remains); the family
still uses two semantic backend builds and one object build. The actual
third-generation compiler and every compiled core input retain their recorded
identities. No compiler rebuild, additional self-host generations, permanent
fixture or test entrypoint was needed for this test-only extension.

The old broad inventory is preserved. A new expected complete inventory replaces
only the two explicitly recorded test hashes, and equals the actual whole file
inventory/content before and after the family run. Compiler, all three stage
images, tools, revision and dirty-source/status checks pass. This supplements
the historical broader run; it does not rewrite its original manifest or
retroactively change either compiler timing cohort.

The 35-file width/conversion archive retains the checks, source patch, producer/
core identities, old/current inventories and exact two-file transition, with
every checksum verified after extraction. These are correctness controls, not
performance samples. Programme runtime/size/RSS and separate profiles remain
pending; source optimisation is still experimental.

## Thirteen-workload measurements

All 39 fresh preparations, 273 warm instrumented compilation profiles and 273
ordinary runtime batches (seven rotations, twenty executions each: 5,460 timed
executions) pass, including every programme-output check and closing source,
fixture, compiler, tool, image, library, revision and worktree guard. The
4,282-file archive was extracted and all checksums verified; 314 omitted image/
object identities retain sizes and hashes. All raw workload rows are preserved.
The original CPU/decode baseline and prior LLVM reference cohorts stay separate.

All thirteen actual predecessor/current direct images compare byte for byte,
match their recorded full SHA256 values, and have equal file/text/allocated
section sizes within each pair. The new literal-mask selector changes none of
these linked workload images. Their runtime role differences therefore cannot
be attributed to changed generated code. This does not establish behaviour or
performance for unmeasured programmes. The independent compiler-build comparison
remains inconclusive; the source optimisation is not promoted.

Runtime medians below are milliseconds per execution; changes and intervals are
paired percentages from 10,000 median bootstrap resamples. These observations
remain listed individually, including both positive and negative intervals.

| Workload | Predecessor ms | Candidate ms | LLVM ms | Observed change % [95% interval] |
| --- | ---: | ---: | ---: | ---: |
| aggregate_calls | 207.487 | 207.418 | 325.678 | -0.015 [-0.321, +0.060] |
| float_math | 59.073 | 59.106 | 96.672 | +0.119 [-0.225, +0.333] |
| hot_loop | 98.122 | 98.229 | 127.815 | +0.109 [-0.101, +0.490] |
| interface_dispatch | 68.542 | 68.677 | 163.858 | +0.197 [-0.009, +0.409] |
| numeric_arrays | 92.096 | 92.228 | 92.243 | +0.181 [+0.014, +0.386] |
| numeric_calls | 115.952 | 115.939 | 159.045 | +0.015 [-0.296, +0.359] |
| numeric_maps | 4.534 | 4.493 | 212.852 | -0.904 [-3.655, -0.311] |
| ownership_allocations | 78.226 | 78.152 | 123.895 | -0.013 [-0.179, +0.049] |
| parse_records | 34.032 | 33.945 | 201.408 | -0.136 [-0.549, +0.180] |
| register_pressure | 25.777 | 25.746 | 31.443 | -0.186 [-0.852, +1.187] |
| string_scan | 27.403 | 27.364 | 29.068 | -0.029 [-0.545, +0.439] |
| syntax_tool | 84.242 | 84.400 | 158.112 | +0.246 [-0.145, +0.256] |
| width_branches | 78.530 | 78.425 | 123.040 | -0.151 [-0.267, +0.100] |

The numeric_arrays observation is +0.181371910% [ +0.014115705%,
+0.386226405% ]. It has a nominal positive interval despite identical images;
the independent fifteen-pair confirmation below extends this workload. The
numeric_maps observation is -0.904278783% [ -3.655127929%, -0.311457175% ],
also in identical images; it is not a code-generation gain. The other eleven
intervals include zero. Do not average these observations into a claimed
improvement or treat the positive interval as a demonstrated compiler regression.

The existing numeric_maps fixture performs independent uint64 XOR and float64
array-add transforms over 4,099 elements and 1,024 repetitions, followed by
observable checksums. It is not a hash-map benchmark. Its LLVM/direct gap is
pre-existing; any future LLVM investigation must inspect array-access IR and
optimisation visibility before choosing a cause or transformation. Floating
reassociation and ownership-effect summaries remain outside this phase.

The per-workload compilation table reports seven phase-instrumented profiles,
not ordinary compile-speed samples. Inclusive IR/spans and exclusive phases are
not additive. Batch time-l job RSS is not direct programme, compiler root/tree,
stack or heap memory. Standalone programme RSS, loaded-section/static-SP
inspection and separate compiler phase/root/tree profiles remain pending.
The prepared images can support those inspections without extra object builds.

## Targeted runtime confirmation

All fifteen alternating numeric_arrays pairs and 600 timed executions pass,
together with original/reused image/source/producer/tool/revision/status checks.
The paired median change is +0.073971738%, with a 10,000-resample 95% bootstrap
interval [-0.072785738%, +0.140263129%]. This does not confirm the original
+0.181371910% observation. Unpaired medians are 92.009/92.086 milliseconds.
The code is identical; no generated-code regression or gain is established.

The confirmation uses two byte-identical copies of the prepared direct images
and no compilation. Only numeric_arrays had a positive interval in the original
cohort, so confirmation is limited to that workload: 30 batches/600 executions,
rather than repeating 390 batches/7,800 executions across unchanged images.
All other observed costs remain in the original table and archive, with the
negative numeric_maps interval explicitly unclaimed as a gain.

The new cohort preserves the original compiled-source revision 00d47824 and
records measurement revision f08b9d11 after ancestry, unchanged compiler/stdlib/
build/performance source, matching worktree status and all five original
identity manifests pass. The original thirteen-fixture list and cohort records
remain intact. Sampling uses the existing runner with fixed root bindings and
direct-only sequence acceptance; its source/revision/status/output checks remain.
The private summariser permits two runtime roles and records LLVM unavailable;
the original LLVM references remain separate. No samples are pooled or removed.

The extracted confirmation archive's individual checksums pass. Batch job RSS
medians of 2,310,144/2,359,296 bytes are not standalone programme/root/tree/heap
measurements or evidence of a practical memory change. Separate resource and
compiler profiles remain required; the optimisation remains experimental.

## Separate compiler phase and memory observations

Both fresh diagnostic builds, observer controls, generated-compiler semantic
checks and all closing source/producer/tool/library/revision/status guards pass.
Phase tracing and nominal 50 ms owned-process RSS sampling are enabled;
allocator-event counters are disabled. These two builds are separate from
ordinary compiler timing and programme runtime cohorts.

| Observation | Predecessor | Candidate |
| --- | ---: | ---: |
| Diagnostic wall seconds | 102.22 | 102.30 |
| Job peak RSS bytes | 972,292,096 | 972,374,016 |
| Sampled compiler peak RSS bytes | 948,781,056 | 900,710,400 |
| Sampled tree peak RSS bytes | 1,088,978,944 | 1,117,028,352 |
| Samples | 954 | 955 |
| Generated compiler file bytes | 11,580,832 | 11,580,832 |
| Text-section bytes | 10,840,952 | 10,840,696 |
| Allocated-section bytes | 11,337,281 | 11,337,025 |

The sampled root peak falls by 48,070,656 bytes while the sampled tree peak rises
by 28,049,408 bytes and job peak RSS changes by only 81,920 bytes. One diagnostic
pair, differing peak definitions, snapshot misses and repeatedly counted shared
pages do not establish a practical RAM reduction or increase. Live heap bytes,
allocation byte volume and total reference-count events remain unavailable.
The earlier add/sub memory question is not resolved by these different producers.

The profiled whole-compiler output has 256 fewer text bytes (64 words), with
every other allocated section size matching and no file-size change. This is
separate from the thirteen smaller workload images, which are byte-identical,
and from distributed dynamic-binary bloat. Neither loaded sections nor file
bytes are programme RSS or heap usage.

| Target phase seconds | Predecessor | Candidate |
| --- | ---: | ---: |
| Dependency/source preparation, exclusive | 2.349 | 2.350 |
| Analysis, exclusive | 1.824 | 1.823 |
| Reachability | 18.038 | 18.101 |
| Validation | 2.854 | 2.860 |
| Direct emission | 51.359 | 51.394 |
| Assembly | 7.561 | 7.595 |
| Native sources | 0.402 | 0.347 |
| Link | 0.115 | 0.111 |

Runtime-static event spans are 6.615/6.606 seconds and inclusive IR spans
5.889/5.885 seconds. Inclusive spans, path groups and exclusive phases are not
additive; these diagnostic values do not demonstrate a throughput change.
Emission and reachability remain the largest recorded target costs. Use those
costs and the metadata-lifetime audit to choose a later bounded allocator or
layout/signature-cache step; the primitive LLVM cache idea remains unimplemented.

The 74-file profile archive was extracted and all checksums verified. Raw phase
traces, process-tree/RSS samples, sections, controls, identities and five omitted
compiler-image identities are retained. Standalone programme RSS and prepared
image stack-adjustment inspection remain pending; no promotion is made.

## Completed image and programme resource observations

All 39 prepared images pass static inspection and one separate standalone
programme RSS observation, including semantic and closing identity checks.
The existing parser's 23 controls pass. No compiler was rebuilt. The 358-file
resource archive was extracted and every checksum verified. A first archive
packaging attempt used the predecessor's date in its output path and failed
before creating an archive; corrected packaging reused the completed diagnostics.

All thirteen direct predecessor/candidate stack-adjustment inventories match.
Direct images use linker-start regions; LLVM images use compact-unwind records
because its link disables function starts. These are labelled region inventories,
not exact frame sizes or live stack depth. Constant stack decrements may include
mutually exclusive paths; other SP writes are reported separately.

Standalone programme RSS ranges from 1,490,944 to 1,900,544 bytes for the direct
predecessor, 1,490,944 to 1,884,160 for the candidate, and 1,753,088 to 2,392,064
for LLVM. Every workload's observation is retained separately. The direct images
are byte-identical; these single observations do not establish a practical RAM
change. Heap bytes remain unavailable.

Disposition: retain this selection on the experimental branch. Seven compiler
pairs and an independent fifteen-pair confirmation show no confirmed throughput
benefit. All thirteen direct programme images are unchanged; targeted runtime
confirmation does not confirm the initial numeric_arrays slowdown. Whole-compiler
text shrinks by 256 bytes in the separate profile pair, without a file-size change.
Correctness passes, but broad performance benefit is unproven. Do not promote the
add/sub, zero-branch or single-bit experiment chain to main on this evidence.
The next isolated step evaluates MADD factor materialisation before broadening
its operand matcher, using the existing immediate/compound test family.
