# Index private borrowed-signature membership

Promoted source `43b5239e` (exact isolated `5bc4d7de`) replaces a linear private signature-membership
list with an owning identity-keyed map. The freshly calibrated
[CPU profile](../arm64-cpu-after-register-fields-2026-10-21/README.md) attributes
13.62% inclusive root CPU to the old scan. That attribution is not a speed-up
prediction. Seven build pairs show **13.71% less compiler build time**; fresh-main verification and retention are recorded below.

Only two compiler files change, 19 insertions / seven deletions. All three
registration sites use one helper. Keys are `rawAddr(sig)`; values retain the
`FnSig` objects, preventing address reuse while registered. Lookup checks both
presence and object identity. Mutable signature contents do not participate in
membership. Presence checking also preserves the old predicate for nil,
including an explicitly registered nil value. Repeated registration stores one
owning reference rather than duplicate references. No ownership-effect summary,
public `FnSig` field, runtime ABI, layout/type cache, allocator policy or generated
instruction selection changes. Backend cache revision remains v20.

## Correctness checkpoint

A temporary consolidated oracle fixture extracts the actual candidate helpers,
actual `SType`/`FnSig`/type-enum definitions, and the predecessor scan. It uses a
minimal state containing the exact production field and constructor assignment;
it is a helper-level test, not proof of all registration/call-site semantics.
Both direct ARM64 and LLVM builds pass **28,130 comparisons each**:

- Distinct signatures with identical initial contents remain distinct.
- Absent and nil signatures match the predecessor predicate.
- Mutation after registration preserves identity membership.
- Duplicate registration and registration after earlier failed lookups agree.
- A temporary signature remains alive when the map is its sole owner.
- Independent states remain independent; both complete executions report zero
  leaked objects and bytes.

The fixture checks all three source registration sites were converted. Closing
fixture, driver, producer and source hashes pass. This adds no permanent test
controller or duplicate semantic builds. The producer is the verified unstripped
register-field main compiler, SHA-256
`f3eae3e7f44bf43118f7981c4ca5f3a11f400564d5eda9f6761072a894013053`.

Three fresh static self-host generations pass with generic ARM64/neon,
optimisation level 2, one worker/shard and one consistent active cache pathname.
Both first/second and second/third normalised images match. The third generation
passes the existing frontend reachability fixture; closing source, driver,
producer and revision guards pass. Durations are diagnostic only. The normal
third-stage producer is **8,904,944 bytes**, 128 bytes more than the immediate
predecessor's normal producer, SHA-256
`34cd8daa3794bb485741a5e45fb4aa18ce8d6eca50bb42a9f944826936a80fa5`.
This is a compiler-source size change, not a generated-programme size result.

Thirteen freshly compiled candidate workload images are byte-identical to the
retained immediate register-field predecessor images and the compatible original
reference images. Before reuse, the previous evidence archive hash and its
extracted payload manifest were checked; all thirteen predecessor image hashes,
original fixtures, prepared inputs, all retained reference images and matching
stdlib sources pass identity checks. All 26 candidate/retained-LLVM semantic
executions pass expected stdout and empty stderr. Closing source, image, fixture,
producer, driver and revision guards pass. The result table accompanies this
report. Identical images do not justify a new runtime timing/RSS cohort.

The first two controller attempts failed before compilation: Apple awk needed
an escaped slash in a character-class regex, then the numeric row-count guard
needed numeric rather than string equality for padded `wc` output. Both failures
and corrections remain in raw evidence; no compiler source correction was needed.

The existing alias-scope, take-collection function-value and mixed class/record
ownership callback families pass direct ARM64 and LLVM, including leak and
expected-rejection checks. Existing stack-migration coverage passes debug,
unoptimised and aggressive configurations on both backends. Gzip stream short
copy passes 14,504 guarded cases each in native, LLVM and native-coroutine modes.
Cancellation waiters and scoped-owner cancellation pass both backends with one
and four workers and a 1,280-byte arena. All closing source/driver/producer
identity checks pass. No repeated allocation-unit build was needed for this
membership-only change.

`borrowed_method_results_test.sh` also ran but fails in the frontend at its two
assignments clearing owners while live borrowed aliases remain. Both the
immediate predecessor and candidate `check` commands return status 1 and
byte-identical diagnostics/stdout for that source. The original failed build,
controller log and both checks are preserved. This is a pre-existing test/rule
mismatch, not a candidate pass or a fixed test. Existing valid alias-scope and
callback families provide the relevant current-rule controls above; no assertion
or production source was weakened to make the failed fixture pass.

The measurements, separate resource checks, acceptance and verified retention
are recorded below. No RAM saving is claimed. Raw fixtures, results, identities,
scripts and producers remain under the ignored work folder.

For future amd64, use owning compiler-private identity indexes for demonstrated
repeated membership scans; do not replace that backend's calling/ownership rules
or key signatures by mutable names or contents. No amd64 result is measured.

## Seven ordinary full-compiler pairs

The complete comparison passes with matching normal self-host-policy producers:
register-field predecessor `b9bf2703…` against isolated identity-index candidate
`34cd8daa…`. Both compile the same frozen candidate compiler/stdlib input with
generic default CPU/neon, balanced optimisation, full static runtime/stdlib and
one worker/shard. Each producer keeps separate dependency-cache contents at one
consistent active pathname. Seven warm pairs alternate order; two initial fresh
dependency-cache observations are reported separately. There is no claim of cold
filesystem caches. No tracing, sampling or concurrent build/test ran inside this
ordinary timing cohort.

| Pair | Predecessor seconds | Candidate seconds | Paired change |
| --- | ---: | ---: | ---: |
| 1 | 54.08 | 44.75 | −17.252% |
| 2 | 52.94 | 45.02 | −14.960% |
| 3 | 53.46 | 46.13 | −13.711% |
| 4 | 54.13 | 45.92 | −15.167% |
| 5 | 52.73 | 45.62 | −13.484% |
| 6 | 52.80 | 46.02 | −12.841% |
| 7 | 51.99 | 45.22 | −13.022% |

Median paired wall-time change is **−13.711185933%**, with a 95% paired bootstrap
interval **[−15.167190098%, −13.021734949%]** from the existing verified summariser
(10,000 resamples, seed 20261019). Separate wall medians are 52.94/45.62 seconds;
user medians 48.82/41.47, system medians 3.66/3.48. These summaries have different
definitions; do not substitute a ratio of separate medians for the paired result.

Warm job peak RSS medians are **841,809,920 / 841,924,608 bytes**, a 114,688-byte
(112 KiB, 0.0136%) increase. This is effectively unchanged practical peak RAM,
not a memory saving. Initial fresh-dependency-cache observations are
66.94/59.24 seconds and 890,257,408/890,552,320 bytes RSS; they are excluded from
warm statistics. Separate calibrated resource/phase diagnostics follow below.

All sixteen compiler outputs have the same normalised content and **8,922,256
bytes** executable size. Raw runtime objects repeat within each producer;
cross-producer objects match after the established exact wrapper-filename
cache-key normalisation. The frontend fixture and closing source, tool, producer,
revision and worktree-status guards pass. All individual rows and output hashes
are retained beside this report. Historical phase inputs differ; do not combine
these percentages into a cumulative speed-up claim.

The read-only follow-up audit identifies no-copy prefix predicates and large
assembly/file-output copies as separate next candidates. Neither is implemented
in this experiment. In particular, possible assembly-buffer and Writefile RAM
savings need actual measurement; CPU attribution is not a heap-size measurement.

## Separate resource and phase diagnostics

Both fresh-dependency-cache diagnostic builds pass with identical normalised
output, frontend checks and closing source/tool/producer/revision/status guards.
The existing periodic process-tree observer passes its subtree/component control.
The existing native observer's source/binary/controls identities were verified
before reuse; fresh zero, freed-64-MiB-pulse, 128-MiB-child separation, status23,
twenty mapped-region teardown and malformed-command controls pass. It uses only
a read-only task-name port and kernel accounting. Neither diagnostic contributes
to the ordinary timing statistics above.

| Quantity | Predecessor | Candidate |
| --- | ---: | ---: |
| Kernel root resident peak, bytes | 890,257,408 | 890,568,704 |
| Kernel root maximum physical footprint, bytes | 882,377,688 | 882,672,600 |
| Native wait4 job RSS peak, bytes | 890,257,408 | 890,568,704 |
| Native 10-ms sampled current root maximum, bytes | 886,685,696 | 883,752,960 |
| Periodic sampled root maximum, bytes | 840,761,344 | 795,934,720 |
| Periodic sampled tree maximum, bytes | 1,004,453,888 | 971,849,728 |
| Executable bytes | 8,922,256 | 8,922,256 |
| Loaded section bytes | 8,692,267 | 8,692,267 |

Kernel resident peak increases **311,296 bytes (304 KiB, 0.0350%)**; physical
footprint increases 294,912 bytes (288 KiB, 0.0334%). These agree with the small
warm-cohort overhead, not a material RAM regression or a RAM saving. Each kernel
root maximum equals both native wait4 and the outer time-l job maximum. Native
raw-row counts, monotonically increasing kernel maxima and compiler PID identity
are checked. Periodic snapshots miss the brief root peaks; their apparent root
and tree decreases must not be presented as measured peak-memory savings. Tree
snapshots also double-count shared pages and depend on sampling time.

The separate traced emission phase is 32.288/24.691 seconds, reachability
5.213/5.214, validation 1.046/1.052 and assembler 6.410/6.483. Diagnostic walls are
67.09/59.93 seconds; observer/tracing overhead and fresh caches make these unsuitable
as ordinary throughput samples. Full phase summaries are retained separately;
exclusive/inclusive times are not added indiscriminately. The thirteen identical
programme images retain their instruction/frame/section layout. No new programme
RSS or runtime timing cohort is claimed. Heap-byte counts and allocation volume
remain unavailable; count-only runtime telemetry is not a heap measurement.

The initial combined driver failed with status125 before compiler code generation:
its shell PID-reporting wrapper performed a second exec, invalidating the native
observer's acquired task-name port. The failed run and partial cache remain
preserved. The corrected driver launches the compiler directly under the unchanged
validated native observer, discovers its PID through an exact executable-path
match in process snapshots, and verifies that PID against the final native
summary. Native controls were reused only after their closing identities passed;
no observer/compiler source change was needed. The corrected two-role run passes.

## Retention before promotion

To keep work-folder use below 3 GB during independent archive extraction,
thirty duplicate cache archives from the preceding register-field phase were
independently extracted from its already fully verified complete archive and
checked against both the archived manifest and every original. Only those exact
duplicates and their verification extraction were removed, saving 188,358,526
bytes. All thirty remain recoverable under `memory-confirm-v2/` in complete
archive `8e17bacca0b17bcd0555e85e6e29152271d7dffabe9d7348689e395ea50811ea`.
Old absolute per-case archive paths require restoration before reuse. Unique
normal/unstripped producers, raw measurements and complete archives remain.

The first duplicate-trim budget guard counted the whole checkout and stopped
before any extraction/deletion. Its corrected guard counts `.bench-work`; the
failure and correction are recorded. This does not alter measured evidence.

The complete new pre-promotion archive passed independent extraction, all **658
payload** hashes and closing originals checks, SHA-256
`7dccbaa9ef9bdae3fe764d0989d2308417c0a1a22f63e556add3f8a9da3e3cd1`.
Only after verification were twelve completed dependency caches and the
verification extraction removed. All compiler images, failed-run artifacts,
raw measurements, controls and complete archives remain. Peak recorded work-folder
use during extraction was 2,844,680 KiB (about 2.913 GB), under 3 GB; post-cleanup
use is 2,532,600 KiB. Local retention is not an off-host backup. Archived input
manifests referring to removed caches require restoration before reuse.

## Acceptance

Accept isolated source `5bc4d7de`: the **13.71% paired compiler-time reduction**
justifies 112 KiB median warm job RSS overhead, 304 KiB diagnostic kernel resident
peak overhead and 128 bytes additional normal compiler-source image size.
Programme outputs, generated compiler content for the same frozen input, loaded
sections and lifecycle semantics remain unchanged in the tested controls. There
is no claim of improved programme runtime/RSS or compiler heap size. The known
pre-existing borrowed-method fixture failure remains recorded separately.
No cache revision, public language or runtime ABI change is needed. Exact source
promotion and fresh-main verification follow this independently verified decision below.

## Fresh main verification

Main commit `43b5239e` exactly matches isolated `5bc4d7de` for compiler and stdlib
sources. A fresh full-static generic/neon/balanced main build, one worker/shard,
with retained symbols passes the frontend reachability fixture and existing mixed
class/record ownership callback family on direct ARM64 and LLVM, including exact
destruction, zero leaks and source-labelled rejection checks. Closing source,
fixture/controller, producer and revision identities pass. No installed compiler
or shared library was replaced. Backend cache revision remains v20.

The useful unstripped main producer is **9,684,752 bytes**, SHA-256
`ab717534d209e6b0603c9a379a912f0ff3b8d95b646ad4e121908718a074e193`.
That is 176 bytes more than the matching symbol-bearing predecessor. Keep this
policy separate from the normal self-host producer (8,904,944 bytes, +128) and
frozen full-runtime comparison outputs (8,922,256 bytes for both producers).
Retain the unstripped image for future caller attribution.

The promotion archive contains **21 payloads**, including its completed build
cache. Independent extraction, all payload hashes and closing originals checks
pass, SHA-256
`faa0163c0ca5224c6d45a074cf78ad19fcb54f3235881b4e6d15bb73417806d3`.
Only then were that cache and the verification extraction removed. Useful
producers, semantic evidence and complete archives remain locally. No additional
permanent test controller or fixture was introduced; the validated predecessor
images avoided thirteen duplicate workload builds.

The next bounded investigation should measure large assembly/file-output copies
for RAM, or no-copy prefix matching for CPU, as detailed in `next-leads.md`.
Neither is included in this promotion. Mutable type/layout caches still need
lifetime and identity proof; public syntax-node construction remains unchanged.

The subsequent file-output experiment independently extracted and verified six
exact copied producer binaries against this complete archive and their surviving
canonical images, then removed those 53,429,280 bytes of duplicates. Unique useful
normal/unstripped producers and all complete archives remain. Restore archived
`compiler-pairs/builders/`, `profiles/builders/` and `profiles-v2/builders/` copies
before rerunning input manifests that reference those paths.

The later assembly-piece lifetime experiment removed additional exact copied
images only after independent extraction from the complete archive and matching
both originals and surviving canonical images. Per-file aliases are recorded in
its retention table. No unique useful normal/unstripped producer or sole output
was removed; restore copied paths before rerunning their original manifests.
