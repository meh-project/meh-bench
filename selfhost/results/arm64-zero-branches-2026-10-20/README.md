# Experimental integer zero branches

**Experimental, not promoted.** This candidate follows compact-layout add/sub
selection at `6ae1fa98`, retaining its unresolved performance/memory questions.
Main has only the independently verified test repairs. Fresh compiler generation,
focused semantics, object-policy controls, three-generation self-host and all
thirteen affected wider families pass. The independent fifteen-pair compiler
confirmation does not establish a throughput gain or confirm the initial
seven-pair slowdown. Programme and separate memory/profile measurements remain
pending; a small compilation cost remains possible. The fresh thirteen-workload
cohort and independent fifteen-pair runtime extension pass without a demonstrated
benefit from the selection change. Separate programme and compiler resource
diagnostics are complete. Retain this candidate as experimental: there is a
small text/file saving, but no broad throughput, runtime or practical RAM gain.
No compiler throughput, programme speed or RAM benefit is claimed.

The existing branch module now selects CBZ/CBNZ for integer equality/inequality
with a literal zero on either side, including groups. It evaluates the integer
operand once through its ordinary expression lowering, preserving width
normalisation. Float and nonzero comparisons retain their original paths.
The existing machine-policy guard excludes none/debug, debug information,
sanitiser and legacy configurations. The parity branch selector is unchanged.
CBZ/CBNZ retain B.cond's signed 19-bit scaled reach; this change does not introduce
TBZ's narrower displacement. Backend cache revision is v15. There is no storage,
floating-point or runtime ABI change.

The existing scalar-local-cache family now includes an eight-row truth table
across signed/unsigned 8/16/32/64-bit values, truncation boundaries, negative values
and both 64-bit extremes. Grouped/effectful comparisons count six evaluations;
expression, floating positive/negative zero and nonzero-literal cases retain
named failures. The same existing object build checks scoped branch shapes.
No test entrypoint was added.

The final focused run passes direct and LLVM semantics, all new branch shapes
and the existing stack/cache assertions. Two earlier attempts remain archived:
the first rejected mistakes in the new fixture (missing `mut` and postfix list
types); the second passed both semantic backends but exposed an old stack oracle.
The predecessor and candidate's affected compound function have identical 22-word
bodies: full allocation holds its target in saved x19, and the oracle mistook
frame saves for spills. Main's independent `03a963cc` repair explicitly selects
the stack pipeline for this scalar-cache family and requires both branch-arm
assignments rather than a particular disassembler label spelling. Its successful
main verification and original failures are preserved in the consolidation
results. Compiler inputs did not change while repairing those test controls,
so no compiler rebuild was needed.

Nine separate object controls use this same fixture with full allocation where
applicable: predecessor, balanced, size, none, debug, undefined sanitiser, debug
information, Cortex-A76 and legacy. All pass their scoped selection/rejection
checks and closing source/producer/tool/revision/worktree guards. Cortex-A76 is
functional assembly evidence only, not execution on Cortex-A76 hardware. These
object controls do not claim additional runtime policy coverage.

At balanced/generic/neon, target text shrinks from **5,908 to 5,612 bytes**, a
296-byte reduction (5.01%, 74 instruction words); complete objects shrink from
8,984 to 8,688 bytes. This is a focused size observation on the existing extended
fixture, not a whole-application performance claim. Other policy rows in
`policy-objects.tsv` are controls, not matched predecessor size comparisons.

`correctness-evidence.tar.gz` retains 169 files: fresh build/producer/source
identities, successful and failed focused records, policy objects/disassembly/
sections, guards, helpers, validated source patches and fixture snapshots. Its
extracted inner manifest passes. The generated compiler payload and dependency
caches are omitted; the compiler has recorded size and hash. Original failed
runs are not relabelled as passes. `focused-verification.log` records the final
successful family.

For future amd64: preserve the same integer/width/evaluation-order proofs, but
choose TEST/CMP and Jcc from amd64 flag uses, operand constraints and short/near
branch costs. ARM64's CBZ has no direct three-operand or flag-lifetime equivalent
to transplant. The existing MIR review remains the architecture reference.

## Three fresh static self-host generations

All three generations pass, and normalised second/third executable contents
are identical. Each stage starts with fresh dependency contents at the same
active cache pathname. Compiler/source inventory, driver/normalisation tools,
revision and worktree closing checks pass. The verified third compiler is the
producer for the affected wider checks.

Observed generation times are 116, 118 and 121 seconds (355 seconds total).
These are correctness observations, not matched throughput samples; they must
not be compared directly with the predecessor's earlier correctness timings to
claim a speedup or regression. The later ordinary compiler cohort below measures
this candidate separately.

`selfhost-evidence.tar.gz` retains the source/compiler/tool identities, stage
logs, normalised fixpoint result and every closing guard; its extracted inner
manifest passes. The three omitted stage payloads retain sizes and SHA-256 hashes.
`selfhost-verification.log` provides the gate summary. Wider correctness and
controlled compilation/runtime/memory/size comparisons remain pending; the
candidate remains experimental.

## Update test controls without rebuilding unchanged compiler inputs

The first wider attempt passes scalar-cache, condition-loop and branch-scope
checks, then fails an old induction-cache object oracle after its direct and
LLVM programme semantics pass. The predecessor and candidate emit exactly the
same 71 instruction words for `cachedLoop`; its x11 transfers use allocated x22,
while the old oracle demands physical stack loads and temporary label spellings.
That original run remains a failure and is retained in the consolidation evidence.

Main's `f610a6a6` repair shares the induction/state fixture preparation, retaining
direct execution with full allocation and LLVM execution. A stack-pipeline
object isolates home assertions before allocation. Numeric backedges/shared
exits and proven register-to-home transfers replace display-specific labels and
physical-load assumptions. The matching-exit, recurrent-home, unit-step and
fallback contracts remain; four malformed controls fail. The complete main
family passes with exactly three compiler calls instead of six, without a new
entrypoint or fixture.

The verified main repairs are merged at `2ff71cb9`. Tree identities for `mehc`,
`stdlib` and `scripts` are exactly unchanged before/after the merge; both tree
records are retained here. The previous fresh compiler and self-host proof
therefore remain applicable. New test definitions and their fresh inventory need
a new wider run; the old failure is not reused as a pass. No compiler source,
cache revision or runtime ABI changes in this checkpoint. The fresh wider runner
will use the same actual third-generation compiler and updated test controls.

## Separate runtime tool commands and fix benchmark paths

The second wider attempt passes all five scalar/loop/branch control families,
including the consolidated induction/state assertions. Constant-branch semantics
also pass on both backends. Its verbose check then rejects legitimate LLVM
commands used to build the cold static runtime, before the programme is assembled
with llvm-mc. The original attempt remains a failure; its raw trace is preserved.

Main's `ba504e49` repair scopes the assertion to programme commands outside
completed static-runtime builds. It still rejects programme opt/llc, missing
llvm-mc and unfinished dependency blocks. The existing constant-branch family
and six real-log controls pass with the verified main compiler. This changes no
compiler output or test entrypoint.

Main's `012a61f6` fixes the workload harness's role/sample-dependent build paths.
Separate cache contents now use one active cache and output path; moves are
outside timing, and failures preserve their active contents. The existing
fixture-selection test covers prepare/warm/cold isolation and failures with stub
builders. The old harness fails the new control. Nine separate real builds and
executions of existing hot_loop pass, with six same-producer direct images
byte-identical across roles and cache modes; LLVM semantics pass. This is narrow
harness correctness evidence, not performance evidence for this candidate.
Future measurements use these fixed paths rather than repeat the earlier
path-dependent cohort and another diagnostic capture. Historical results remain
separate. The consolidation report retains raw proof and source/tool identities.

The verified main fixes are merged here with unchanged mehc/stdlib/scripts tree
identities, recorded before and after. Compiler input hashes still pass; no fresh
compiler/self-host rebuild is needed for these test/harness edits. A fresh wider
run with the updated controls remains required, followed by controlled compiler
and workload measurements. The zero-branch compiler remains experimental.

## Completed wider verification with the third-generation compiler

The fresh `wider-v3` run completes all thirteen affected families, followed by
successful source/inventory, compiler/tool/library, revision and worktree closing
checks. `wider-verification.txt` names each completed family. This includes the
scalar/branch/loop controls, machine allocation/frame pipeline, UBSan and ASan,
LLVM/direct shared C ABIs, interface ABI, closure adapters, profile callbacks,
coroutine calls and lexical scopes, stack migration/growth/cancellation, and both
gzip core backends with one shared helper matrix. Coroutine scope/cancellation
controls cover one and four workers. Expected UBSan status-134 traps are diagnosed
successes, not discarded failures. Optional programme RSS was unavailable in the
constant-branch family; no memory result is inferred from that check.

The combined gzip gate passes differential/codec controls, 1,740 stream-table
endpoint cases and four reserved codes, 4,436 quick-match cases per backend,
10,341 match-length cases, 3,072 guarded insertion cases, 17,949 inflate-copy cases
and 14,504 short-stream-copy cases in their existing configurations. The helper
matrix runs once; no additional test entrypoint or fixture was introduced.

`wider-evidence.tar.gz` retains 54 raw test/driver/source/tool/identity/guard files,
plus hashes and sizes for omitted non-cache executables. Its extracted inner
manifest passes. Compiler/library identities are in the tool manifest; dependency
caches and executable payloads are omitted. Earlier failed branch-family attempts
are preserved separately in the archive and are not relabelled as original
passes. The archiving helper initially needed an empty-file handling correction;
no compiler source, test result or raw gate record changed for that repair.

Correctness evidence supports measuring this candidate. It does not establish
compiler throughput, representative programme runtime, RSS or whole-programme
size benefits. The original baseline and LLVM references remain separate; next
compare with the add/sub14 predecessor using the controlled paths and ordinary
serial compiler-build harness. Performance acceptance and promotion stay open.

## Seven alternating ordinary compiler-build pairs

The verified add/sub14 third-generation compiler and zero-branch15 third-generation
compiler each build the same frozen main input at `dfef0506`, using balanced,
generic ARM64, neon and full static libraries. The existing self-host comparison
harness uses one active cache/output pathname with separate dependency contents.
Tracing, counters and process-tree sampling are disabled; filesystem caches are
retained. Initial fresh-dependency observations are separate from warm samples
and do not represent physically cold filesystem caches.

All sixteen complete builds, generated-compiler semantic checks, required
coroutine controls, per-builder normalised image/runtime archive checks and
closing source/compiler/tool/revision/worktree guards pass. Both roles use the
same compiler inputs and paths; output equivalence is required within each role,
allowing the candidate's intended output changes between roles.

The seven paired warm wall-time changes have a median **+2.1723%** slowdown, with
a deterministic 10,000-resample paired-median bootstrap interval of
**[+0.2287%, +7.6395%]**. Unpaired wall-time medians are 92.26 seconds for the
predecessor and 94.81 seconds for the candidate. The seven pairs are too few to
accept the change; run fifteen fresh alternating pairs and retain this cohort
separately. Slower samples three and four remain included. Their longer wall
versus CPU gaps do not establish a cause and are not grounds to discard them.

| Warm pair | First role | Predecessor wall (s) | Candidate wall (s) |
| --- | --- | ---: | ---: |
| 1 | predecessor | 92.99 | 95.01 |
| 2 | candidate | 92.47 | 94.81 |
| 3 | predecessor | 94.62 | 102.00 |
| 4 | candidate | 91.76 | 98.77 |
| 5 | predecessor | 91.84 | 92.05 |
| 6 | candidate | 92.26 | 91.80 |
| 7 | predecessor | 92.15 | 92.63 |

The separate initial observations are 102.98 and 106.17 seconds respectively.
Warm median BSD time-l job RSS is 925,532,160 versus 925,073,408 bytes, a
458,752-byte difference. This is neither sampled root/process-tree residency nor
heap allocation and does not demonstrate a practical RAM benefit. Initial job
RSS is 972,800,000 and 972,275,712 bytes, retained separately.

Every generated predecessor image is 11,597,344 file bytes and every candidate
image 11,580,832 file bytes, a 16,512-byte reduction. These static test compiler
file sizes do not establish instruction/loaded-section sizes, stack usage, heap
usage or a reduction in the distributed dynamic compiler's duplication. Separate
section/frame/process-tree profiling and thirteen-workload programme comparisons
remain required. No result promotes this candidate to main.

`compiler-summary.tsv` holds the paired statistics. `compiler-samples.tsv`
retains every observation including CPU time, job RSS and executable size.
`compiler-evidence.tar.gz` retains 213 files: raw logs and measurements, source/
producer/tool identities, policies, guards, drivers and summary code. Its extracted
inner SHA-256 manifest passes. Dependency caches and Mach-O images are excluded;
omitted non-cache image sizes and hashes are recorded. The original baseline,
LLVM and add/sub results remain separate.

## Independent fifteen-pair compiler confirmation

All fifteen fresh alternating warm pairs and the two separate initial builds
pass. The same verified add/sub14 and zero-branch15 third-generation producers
build unchanged main compiler inputs, with the same flags, active paths and
per-builder dependency isolation as the seven-pair cohort. Generated-compiler
semantic checks, required coroutine controls, normalised output/runtime-archive
checks and all closing source/producer/tool/revision/worktree guards pass.
The seven- and fifteen-pair samples are retained as separate cohorts, without
pooling or discarding observations.

The paired median wall-time change is **+0.0536%**, with a deterministic
10,000-resample paired-median bootstrap interval of **[-0.1654%, +0.8872%]**.
This does not confirm the initial seven-pair slowdown and does not establish a
compilation gain or exact equivalence. A small cost remains possible. Unpaired
warm wall-time medians are 93.03 seconds for the predecessor and 92.95 seconds
for the candidate; their ratio is a different statistic from the paired median.
No cause is assigned to differences between cohorts or the faster late samples.

| Warm pair | First role | Predecessor wall (s) | Candidate wall (s) |
| --- | --- | ---: | ---: |
| 1 | predecessor | 92.75 | 94.08 |
| 2 | candidate | 91.87 | 92.09 |
| 3 | predecessor | 91.30 | 92.11 |
| 4 | candidate | 94.41 | 94.34 |
| 5 | predecessor | 93.67 | 93.77 |
| 6 | candidate | 93.39 | 92.83 |
| 7 | predecessor | 91.94 | 93.47 |
| 8 | candidate | 93.40 | 92.95 |
| 9 | predecessor | 93.25 | 93.30 |
| 10 | candidate | 93.56 | 92.78 |
| 11 | predecessor | 93.03 | 94.88 |
| 12 | candidate | 92.69 | 94.12 |
| 13 | predecessor | 93.20 | 92.70 |
| 14 | candidate | 90.68 | 90.53 |
| 15 | predecessor | 90.78 | 90.69 |

The separate initial fresh-dependency observations are 106.01 and 105.68 seconds
respectively. Initial job RSS is 972,816,384 and 972,275,712 bytes. These are not
warm samples or physically cold filesystem-cache measurements. Warm median BSD
time-l job RSS is 925,548,544 versus 925,073,408 bytes, a 475,136-byte difference;
it does not measure root/process-tree residency, heap bytes or allocation volume.
All predecessor output files remain 11,597,344 bytes and all candidate output
files 11,580,832 bytes. The 16,512-byte static compiler file reduction repeats;
loaded-section, instruction, stack and distributed dynamic-size results remain
separate questions.

`compiler-confirmation-summary.tsv` and `compiler-confirmation-samples.tsv`
retain the statistics and every raw resource row. The extracted inner manifest
of `compiler-confirmation-evidence.tar.gz` verifies 384 files, including source,
producer and tool identities, raw logs, policies, drivers and closing guards.
Dependency caches and non-cache Mach-O payloads are omitted; payload hashes and
sizes are retained. The original sandbox preflight failed before any timed build
because CPU identification was denied. Its files and captured failure are retained
separately in this archive; the escalated retry is the completed cohort. The
preflight is not counted as a measured sample.

The candidate remains experimental. Complete the fresh thirteen-workload
predecessor/direct/LLVM comparison and separate resource diagnostics before
considering promotion. Neither the focused text saving nor the inconclusive
compiler comparison alone establishes a programme-speed or RAM benefit.

## Fresh thirteen-workload comparison on fixed build paths

All 39 preparation builds/executions, 273 warm instrumented compilation
builds/programme checks, and 273 runtime batch rows pass. Each runtime batch
contains twenty validated executions: 5,460 timed executions total, with seven
rotating predecessor/current-direct/current-LLVM samples per workload. Source,
compiler/producer, tool, fixture, programme, revision and worktree closing guards
pass. The current fixed-path harness is used directly; no old prepared images or
role-dependent build paths are reused. Balanced/generic/full-static policies and
neon for both direct roles match. Original baseline and LLVM cohorts stay separate.

Every paired runtime interval includes zero, so this cohort establishes no
runtime gain or regression. Retain all observations and extend these small
comparisons with fifteen independent alternating direct pairs of twenty
executions. Keep the LLVM reference and this seven-sample cohort separate from
that extension. Positive median changes below are costs, not hidden in an
aggregate; negative values favour the candidate. Intervals use the same
10,000-resample paired-median bootstrap as the compiler comparison.

| Workload | Predecessor median (s) | Candidate median (s) | LLVM median (s) | Paired change | Bootstrap interval |
| --- | ---: | ---: | ---: | ---: | ---: |
| aggregate_calls | 0.207407 | 0.207261 | 0.326069 | -0.091% | [-0.214%, +0.065%] |
| float_math | 0.059037 | 0.059205 | 0.096649 | +0.373% | [-0.245%, +0.856%] |
| hot_loop | 0.098129 | 0.098179 | 0.127706 | -0.031% | [-0.082%, +0.082%] |
| interface_dispatch | 0.068630 | 0.068644 | 0.163725 | +0.051% | [-0.289%, +0.410%] |
| numeric_arrays | 0.092804 | 0.092757 | 0.092216 | -0.110% | [-0.170%, +0.115%] |
| numeric_calls | 0.115829 | 0.115985 | 0.159093 | +0.044% | [-1.053%, +0.092%] |
| numeric_maps | 0.004466 | 0.004450 | 0.212993 | -0.294% | [-0.804%, +0.134%] |
| ownership_allocations | 0.078074 | 0.078104 | 0.123830 | -0.051% | [-0.335%, +0.154%] |
| parse_records | 0.033831 | 0.033870 | 0.201734 | -0.136% | [-0.553%, +0.234%] |
| register_pressure | 0.025765 | 0.025854 | 0.031342 | +0.093% | [-0.296%, +1.197%] |
| string_scan | 0.027456 | 0.027431 | 0.029092 | +0.377% | [-0.586%, +0.668%] |
| syntax_tool | 0.084361 | 0.084412 | 0.158041 | +0.024% | [-0.050%, +0.129%] |
| width_branches | 0.078390 | 0.078504 | 0.122804 | +0.110% | [-0.141%, +0.157%] |

Twelve complete predecessor/candidate prepared executables are byte-for-byte
identical, using the recorded SHA-256 identities that pass the closing programme
check. Only `syntax_tool` differs. Its text section shrinks from 326,172 to
325,908 bytes (264 bytes, 66 instruction words), and total allocated section
bytes from 354,372 to 354,108. Both complete files remain 404,464 bytes. The other
twelve pairs also match text, section totals and file sizes. File size therefore
hides this small text reduction. Allocated section totals include zero-fill;
none of these values is programme RSS, heap usage or live stack depth.
`programme-direct-identity.tsv` records each pair's whole-image hashes. Identical
produced code does not support attributing their small runtime differences to
this selection change; the timing observations remain retained.

`programme-static-summary.tsv` retains all 39 preparation/section/resource rows.
`programme-compile-summary.tsv` retains the per-workload/backend medians of the
seven phase-traced builds, including each phase and reported job RSS. These
instrumented compilation profiles are diagnostics, distinct from ordinary
compiler-build throughput. Phase span, inclusive IR and exclusive components
are not additive. `programme-runtime-summary.tsv` retains all thirteen runtime
comparisons, including individual ranges. Timed batch RSS may include its shell
or descendants, so it is not a standalone programme RSS or heap measurement.
Separate compiler root/tree and direct programme RSS observations remain pending.

`programme-evidence.tar.gz` retains 4,277 files, with an extracted inner manifest
that passes. It contains all raw preparation, compilation, runtime, semantic and
closing-guard records, source/compiler/tool identities, actual fixed-path harness,
drivers and summary code. Dependency caches and executable/object payloads are
omitted; 314 non-cache image sizes and hashes remain. The raw identities already
in that archive reproduce the additional direct-identity table. No failed run is
relabelled, and no performance acceptance or source promotion follows this gate.

The existing stripped programme images retain Mach-O linker function-start
records. A separate analysis will test whether they suffice for a static
stack-adjustment inventory without another 39 compiler builds. Such regions
include linked runtime code and do not restore source function names or establish
exact frames, live stack depth or heap bytes. This analysis and its controls are
still unrun; the observed `hot_loop` table only establishes feasibility.

## Fifteen-pair direct-runtime extension

All thirteen workloads complete fifteen strictly alternating direct pairs with
twenty validated executions per role/sample: 390 batch rows and 7,800 timed
executions. Every pair-order, status/output, original/reused image, compiler,
fixture, tool, source, revision and worktree closing guard passes. The original
seven-sample/twenty-execution three-role cohort and LLVM references remain
separate. This extension reuses 26 byte-identical image copies; no compiler runs.

No interval lies wholly on the slowdown side. The positive paired medians
below remain recorded costs with inconclusive intervals, rather than being
averaged away. String scanning and numeric calls have small apparent negative
intervals, but their complete predecessor/candidate executables are identical:
these do not establish a benefit caused by generated code. The only changed
image, syntax_tool, remains inconclusive at +0.0889%, with interval
[-0.0913%, +0.2183%]. No broad speedup or exact timing equivalence is claimed.

| Workload | Predecessor median (s) | Candidate median (s) | Paired change | Bootstrap interval |
| --- | ---: | ---: | ---: | ---: |
| aggregate_calls | 0.207622 | 0.207598 | -0.005% | [-0.105%, +0.149%] |
| float_math | 0.059066 | 0.059058 | -0.176% | [-0.320%, +0.256%] |
| hot_loop | 0.098066 | 0.098127 | +0.030% | [-0.068%, +0.136%] |
| interface_dispatch | 0.068641 | 0.068605 | -0.138% | [-0.339%, +0.395%] |
| numeric_arrays | 0.092144 | 0.092119 | -0.029% | [-0.084%, +0.047%] |
| numeric_calls | 0.115972 | 0.115915 | -0.044% | [-0.138%, -0.015%] |
| numeric_maps | 0.004494 | 0.004497 | -0.066% | [-0.702%, +0.356%] |
| ownership_allocations | 0.077863 | 0.077942 | +0.005% | [-0.077%, +0.206%] |
| parse_records | 0.033883 | 0.033954 | +0.236% | [-0.383%, +0.866%] |
| register_pressure | 0.025803 | 0.025747 | -0.279% | [-0.475%, +0.086%] |
| string_scan | 0.027376 | 0.027342 | -0.205% | [-0.285%, -0.091%] |
| syntax_tool | 0.084310 | 0.084339 | +0.089% | [-0.091%, +0.218%] |
| width_branches | 0.078515 | 0.078411 | -0.036% | [-0.158%, +0.105%] |

The first attempt stops before any timed sample because the unchanged runner's
revision guard sees the earlier copied preparation revision, before main's
evidence-only checkpoint. Its failed log, helper, metadata and untimed warm
validations are preserved separately, without relabelling it a pass. The fresh
reuse set retains the original compiled-image source revision and records the
current measurement revision only after ancestry, an empty compiler/stdlib/
build-script/mehkfile/performance-input diff, the same working-tree inventory and
all five original source/producer/fixture/programme manifests pass. Both revision
records and their proof policy are hashed. The runner's revision guard remains
unchanged. No image or compiler bytes change for this metadata correction.

The runtime-confirmation summary and samples tables retain all workload
statistics and every batch row. The extracted inner manifest for
runtime-confirmation-evidence.tar.gz verifies 3,486 files, including the failed
untimed preflight, its original helper, current/original revision provenance,
actual original/adapted runner and summary code with their diffs, raw outputs and
timings, all pair-order/identity/closing guards and policy. Fifty-two omitted
image identities record the 26 current copies and 26 copies in the preserved
failed preflight. No dependency or compiler build was repeated.

The candidate remains experimental. The runtime extension does not justify
attributing a gain to this selection change. Its focused text saving and static
compiler file saving are retained as separate observations; compiler root/tree,
standalone programme RSS and static stack-adjustment diagnostics still need their
separate runs. Batch job RSS is not promoted to a programme or heap measurement.

## Separate programme RSS and linked-image stack inventory

All 39 standalone programme resource observations and their status/output and
closing source/producer/fixture/programme/tool/revision checks pass. They reuse
the existing validated executables: no compiler runs. Timeout surrounds time-l,
whose immediate measured child is the programme, without the timed batch shell.
These are single diagnostic observations, separate from the runtime cohorts.

| Workload | Predecessor RSS (bytes) | Candidate RSS (bytes) | LLVM RSS (bytes) | Direct change (bytes) |
| --- | ---: | ---: | ---: | ---: |
| hot_loop | 1490944 | 1490944 | 1753088 | 0 |
| float_math | 1490944 | 1490944 | 1769472 | 0 |
| string_scan | 1884160 | 1884160 | 2015232 | 0 |
| interface_dispatch | 1507328 | 1490944 | 1785856 | -16384 |
| numeric_arrays | 1802240 | 1802240 | 2097152 | 0 |
| numeric_maps | 1802240 | 1802240 | 2113536 | 0 |
| numeric_calls | 1507328 | 1507328 | 1769472 | 0 |
| parse_records | 1490944 | 1490944 | 1753088 | 0 |
| syntax_tool | 1769472 | 1785856 | 2392064 | 16384 |
| register_pressure | 1523712 | 1507328 | 1769472 | -16384 |
| width_branches | 1507328 | 1507328 | 1802240 | 0 |
| aggregate_calls | 1490944 | 1490944 | 1769472 | 0 |
| ownership_allocations | 1507328 | 1507328 | 1785856 | 0 |

Direct observations range from 1,490,944 to 1,884,160 bytes. Ten pairs match;
interface dispatch and register pressure are one 16 KiB page lower, and syntax
is one page higher. Identical images also show a one-page difference. These
single observations establish neither a RAM gain nor a sustained increase.
RSS includes resident mapped code/data and is not heap bytes or allocation volume.
Very short observations can round to 0.00 seconds; their timings are not reused
as throughput samples. Every raw observation remains in the archive/table.

All 39 static image inventories also complete, with original/reused source,
producer, fixture, programme and disassembler identity checks passing. Ten
existing SP parser controls, seven linker-boundary controls and six new unwind
metadata controls pass. The first attempt stops at the LLVM image's missing
linker table and remains preserved as a failure, with its helper and partial data.
The current LLVM Mach-O link explicitly uses -no_function_starts; its compact
unwind records remain available. Direct images use linker-start regions, while
LLVM uses separately labelled unwind-record regions within the actual text
section. Out-of-text unwind metadata is explicitly counted, not silently used as
code. Every decoded text instruction belongs to one non-empty region.

This avoids 39 additional compiler builds. Both inventories cover linked runtime
and native text; they do not restore source function names. Unwind records can
combine functions, so their region counts and maxima are not directly comparable
to direct linker-start regions. Direct maximum region sums of constant SP
decrements are 256–704 bytes and match between each producer. LLVM maxima are
848–3,712 bytes using its different partition. These are textual decrement sums,
not exact per-function frame sizes, live stack depth or total caller/callee
stack use. Two other SP writes per direct image and four per LLVM image remain
explicitly counted, including stack-switching code. Exact frame/heap quantities
are unavailable from this inventory; do not infer them from these bounds or RSS.

The extracted manifest of image-resource-evidence.tar.gz verifies 348 files.
It retains all raw boundary/unwind metadata, disassembly, region records, resource
outputs, failed first attempt, current/original helper, recorded control transcript,
link-flag observation, policies and closing identities. The separate tables and
stack-region-policy.txt retain all 39 backend/workload rows and interpretation
limits. No image payloads or dependency caches are duplicated.

Separate compiler phase/root/process-tree RSS builds remain pending. Neither
these resource observations nor completed runtime cohorts promote the compiler
changes; all earlier unresolved costs remain recorded.

## Separate compiler phases, root/tree RSS and sections

Both separate diagnostic compiler builds, observer controls, generated-compiler
semantic checks and all closing source/producer/tool/revision/worktree guards
pass. They use the preserved verified add/sub14 and zero-branch15 producers to
compile the same unchanged main13 input with generic/balanced/neon/full-static
flags. Each role starts with fresh dependency contents at one active cache and
output path. Phase tracing and nominal 50 ms owned-process-tree RSS sampling are
enabled; allocator-event counters are disabled. These are not throughput samples.

| Observation | Predecessor | Candidate |
| --- | ---: | ---: |
| Diagnostic wall (s) | 102.40 | 102.26 |
| BSD time-l job peak RSS (bytes) | 972,816,384 | 972,275,712 |
| Sampled compiler root peak RSS (bytes) | 944,914,432 | 944,340,992 |
| Sampled owned-tree peak RSS (bytes) | 1,104,216,064 | 1,104,035,840 |
| Process-tree samples | 954 | 950 |
| Complete static compiler file (bytes) | 11,597,344 | 11,580,832 |
| Text section (bytes) | 10,856,632 | 10,840,952 |
| Allocated section sum (bytes) | 11,352,955 | 11,337,275 |

The sampled root difference is 573,440 bytes and tree difference 180,224 bytes.
Neither single observation establishes a practical RAM gain. Samples can miss
brief peaks; the time-l job maximum can belong to a descendant. Summed tree RSS
can count shared pages repeatedly. Heap bytes, allocation volume and exact live
stack depth remain unavailable. These values are separate from the standalone
programme RSS observations and file/section sizes.

The 16,512-byte static compiler file reduction repeats. All 15,680 bytes of the
allocated-section reduction are in text: 3,920 instruction words. Other section
sizes match. Section sums include zero-fill and exclude segment padding and some
link metadata; they are not resident memory. These full-static test images do
not establish a fix for the distributed dynamic compiler's duplicate stdlib code.

| Target phase | Predecessor (s) | Candidate (s) |
| --- | ---: | ---: |
| Dependency/source preparation, exclusive | 2.374 | 2.342 |
| Analysis, exclusive | 1.820 | 1.815 |
| Reachability | 18.141 | 18.152 |
| Validation | 2.860 | 3.005 |
| Direct emission | 51.552 | 51.498 |
| Assembly | 7.622 | 7.664 |
| Native sources | 0.411 | 0.364 |
| Link | 0.112 | 0.118 |

Runtime-static preparation spans 6.626/6.604 seconds, with inclusive IR phases
5.889/5.888 seconds. Phase spans, inclusive and exclusive measures are not
additive. Preserve these trace observations without converting their small
differences into speed claims; the independent ordinary fifteen-pair compiler
comparison remains +0.0536%, interval [-0.1654%, +0.8872%].

The extracted manifest of profile-evidence.tar.gz verifies 74 files, retaining
raw traces, process-tree samples, sections, resource/semantic/observer controls,
source/compiler/tool identities and every closing guard. Five omitted compiler
image sizes and hashes are retained. The phase text and summary table expose
these costs independently from the ordinary compiler/runtime cohorts.

## Disposition and remaining bounded work

Keep this candidate on experiment/arm64-zero-branches, following the still
experimental add/sub predecessor. Correctness and three-generation self-host
hold. The ordinary compiler comparison and sole changed runtime workload show
no demonstrated gain; tiny apparent gains in twelve unchanged image pairs have
no generated-code explanation. The focused 296-byte test text saving,
264-byte syntax-tool text saving and 15,680-byte compiler text saving remain
valid size observations, rather than a blanket performance claim. Single RSS
observations do not settle the predecessor's earlier unresolved memory question.
Main contains the archived evidence without the compiler source changes.

Continue separately with single-bit mask branches and compatible 64-bit
multiply-add/subtract. Preserve width/evaluation-order/checked-policy fallbacks
and conditional branch reach, and keep each source step independently tested and
measured. Direct emission and reachability dominate these compiler profiles;
after the remaining local selections, use that evidence and the existing
metadata-lifetime audit to select one bounded allocator or layout/signature-cache
experiment. No virtual expression allocation, ownership summaries, floating-point
lowering or runtime ABI change is justified by this checkpoint.
