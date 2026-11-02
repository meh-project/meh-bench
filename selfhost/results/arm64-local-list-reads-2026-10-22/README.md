# Borrow primitive reads from owning local lists

Accepted implementation, validated as `8e5f1ebc` and now promoted on main. This investigates
redundant receiver retain/release operations, using the existing registered
owning-slot metadata rather than new ownership-effect summaries. No throughput
or memory benefit was established at the initial checkpoint; the controlled
compiler comparison now follows below.

Only integer results from a named, registered owning local qualify. The index
must consist of integer literals/local names, parentheses and addition/subtraction,
with recursion bounded at eight. Borrowed/conditional slots, fields, globals,
temporary receivers, calls, managed results, floating point and unknown nodes
retain the ordinary path. The existing allocation-policy gate preserves debug,
none, size, debug-info, sanitiser and stack/legacy policies. Stores keep their
protection across subsequent value evaluation. Bounds checks, normalisation and
evaluation order are unchanged. Generated-output cache revision is v21 in this
accepted implementation; main now uses v21.

## Initial correctness and actual output

A fresh compiler builds from the isolated source. The existing frontend fixture,
strings family (135 checks per backend) and indexed-list family pass on direct
ARM64 and LLVM, followed by closing source/producer/driver/status checks.

A temporary single programme batches all eight signed/unsigned integer widths,
local arithmetic indices, borrowed/field/temporary receiver fallbacks, index
calls replacing an owning class field, and stores whose RHS replaces that field.
Accepted compiler, candidate and LLVM images pass exact stdout and empty stderr.
Five dispatched out-of-range cases per image cover negative, end, signed minimum,
signed maximum and unsigned maximum indices. All fifteen abort with the runtime
list-index/out-of-range diagnostic. Three builds cover the entire dispatch table;
no permanent test or controller is added.

Two temporary-fixture mistakes are retained explicitly. The first wrongly
expected closure assignment to replace an outer local, contradicting capture by
value (specification line 224); baseline exited 7. The corrected owner-replacement
case captures a class reference. The second used argv as though it included the
programme name (specification line 1120); baseline took the normal path instead
of dispatching. Both original fixtures, drivers, images and logs remain. The
final fixture uses actual runtime trap text and saves statuses for normal runs.
Neither correction changes compiler source or relaxes a compiler failure.

Disassembly of the actual old/new images confirms one fewer retain and release
call site for every integer width and both signed/unsigned index functions,
with listBounds call sites preserved:

| Read | Accepted instruction bytes | Candidate instruction bytes |
| --- | ---: | ---: |
| Owned local int8/16/32 and uint16/32 | 292 | 260 |
| Owned local int64/uint64 | 280 | 248 |
| Owned local uint8 | 272 | 244 |
| Local signed index | 256 | 224 |
| Local unsigned index | 252 | 220 |
| Explicit borrowed parameter | 200 | 200 |
| Field receiver | 192 | 192 |
| Temporary receiver | 168 | 168 |
| Field replacement during index evaluation | 576 | 576 |
| Field replacement during store RHS evaluation | 704 | 704 |

Fallback retain/release/bounds call counts agree. The initial analyser omitted
plain top-level symbols and counted only listRelease, missing bytesRelease. Its
failed analysis is retained; the corrected analyser covers the complete required
symbol set and both release functions, reusing existing programme images without
recompilation. These are code/call-site counts, not runtime measurements.

The compiler images used for the initial helper listing were both emitted by the
accepted compiler; their equal copyStringBytes output cannot prove this new
lowering improves that hotspot. The initial audit assumed its source parameter was borrowed; the actual
candidate-generated probe below corrects that assumption. Do not infer a
whole-build gain from a helper listing alone.

Three-generation fresh static self-host verification passes as recorded below.
Policy/fallback checks, calibrated resource profiling and controlled immediate-
predecessor compiler/programme comparisons are completed below. Preserve
all allocator limits and public/runtime ABI. The local-slot proof could inform
future amd64, but its own lowering and ABI require independent validation.

Local raw evidence and failed preflight records are retained under
`.bench-work/evidence/arm64-local-list-reads`. No installed or root compiler is
replaced. No performance acceptance is implied by this checkpoint.

## Three-generation static verification and retention

All three generations build from the frozen `8e5f1ebc` source, with generic
ARM64/neon, full static libraries, one worker/shard and fresh cache contents at
a consistent active pathname. Generations two and three have equal normalised
content. The third-generation frontend fixture and closing source, producer,
original driver, finaliser and revision checks pass.

The original wrapper carried an extra generation-one/two equality assertion
from the library-only phase. It stops after the standard self-host gate already
passes. Generation one is emitted by the predecessor backend, while generation
two is emitted by the changed backend; a content difference is expected here.
The finaliser verifies the two/three fixpoint and all closing identities using
existing images; no build is repeated. The original mismatch and both hashes
remain, rather than being hidden as a successful wrapper exit.

Generation one is 8,905,184 bytes; generations two and three are 8,872,160 bytes,
**33,024 file bytes smaller** for the same frozen compiler source. This comparison
is not against an older compiler built from different source. Loaded sections,
fixed entry frames and programme memory are reported separately below.
The normal third-generation producer SHA-256 is
`41c7c76391d6a79b32b72afea55f4e93ea1194f03b6fdced9e6b9e7dd094d9f8`.
Diagnostic generation walls 57/56/52 seconds are not a controlled timing cohort.

The initial-gates archive SHA-256 is
`3fb1e4e599de185b75f57a55b26ac64fc64c25c71cba69244b065db4b5ad68e0`.
Each independently extracted payload size/hash, full stream consumption and
closing original passes before seven completed caches are retired. All unique
normal/unstripped producers, three stage images, failed/final fixtures, drivers,
logs and assembly remain. Restore caches for original manifests. Retention is
local, not off-host backup. Work-folder usage is 2,870,480,896 bytes after this
retention step, below the 3 GB limit. At this checkpoint, compiler performance and full programme/resource/lifecycle
acceptance were still pending; their completed results follow below.

## Expanded fallback and policy checks

One expanded temporary programme covers call indices, an index deeper than the
closed whitelist, managed values, floats, booleans and a real strings.Join call.
Baseline/candidate balanced, none, size and debug images, plus matching LLVM
balanced output, all pass exact stdout and empty stderr. Nine builds cover all
cases and policies; the previously verified fifteen bounds traps are not repeated.
No permanent fixture or controller is added.

The **complete none/size/debug executable contents match** between baseline and
candidate after the previously controlled narrow normalisation: UUID/signature
metadata and only the exact runtime-wrapper filename key in the C-string section.
Independent normaliser controls pass again. Balanced call/deep/managed/float/bool
fallbacks retain instruction sizes and retain/release/bounds call counts.

Actual new-generated copyStringBytes shrinks **460 → 432 instruction bytes**,
with retain sites **2 → 1**, release sites **4 → 3**, and both bounds sites
preserved. The destination store still retains its receiver. Ordinary top-level
collection parameters own their slots here; method/function-interface borrowing
registration does not classify this helper as borrowed. Explicit borrow-parameter
fallbacks remain verified. The first analyser asserted this helper must be
unchanged, based on the incorrect read-only assumption; its failure is preserved.
The finaliser checks existing output and original identities without rebuilding
or weakening the source ownership guard. Source remains frozen at `8e5f1ebc`.

## Seven alternating compiler-build pairs

All producers compile the identical frozen candidate compiler/stdlib source,
with generic CPU/neon/balanced/full static libraries, one worker/shard, fixed
active cache/output/TMPDIR paths and independent cache contents per role. The
accepted shared-search producer is compared with the fresh third-generation
candidate. Builds, tests, profiling and benchmarks do not run concurrently.

| Pair | Accepted seconds | Candidate seconds |
| --- | ---: | ---: |
| 1 | 43.91 | 39.94 |
| 2 | 43.68 | 39.60 |
| 3 | 43.95 | 39.97 |
| 4 | 43.89 | 39.99 |
| 5 | 43.59 | 40.02 |
| 6 | 43.87 | 39.91 |
| 7 | 43.93 | 39.92 |

The **median paired change is −9.0412%**, seeded 10,000-resample interval
**[−9.1282%, −8.8859%]**. All pairs favour the candidate. Separate medians are
43.89/39.94 seconds, user times 39.57/35.88 seconds. Do not multiply this result
into historical percentages from different inputs/cohorts. No new LLVM compiler-
throughput comparison is made in this cohort.

Median job maximum RSS is **842,645,504 / 841,449,472 bytes**, a modest
1,196,032-byte reduction (about 0.14%). This is not a demonstrated substantial
RAM saving, a heap measurement or an independent kernel-root/process-tree sample.
Generated compiler files are consistently **8,922,464 / 8,889,440 bytes**,
33,024 bytes smaller. These differ from the self-host producer file sizes above;
loaded sections and stack remain separate measurements.

Initial fresh dependency-cache observations, excluded from warm statistics, are
56.35/51.32 seconds and 891,584,512/890,568,704 bytes job maximum RSS. These are
not physical-cold-cache measurements. Each role's eight outputs repeat under
normalisation; every generated compiler passes the frontend fixture. Distinct
cold outputs pass native code-generation/coroutine smoke checks, including exact
zero-leak output. Raw runtime objects repeat per role and agree cross-role after
only the exact wrapper key is normalised. All source/tool/producer/revision/status
closing guards pass. The unchanged paired-summary reader is hash-pinned.

The first benchmark preflight stops at a sandbox-denied CPU-identification
sysctl, before any measured build. Its partial output is retained. The unchanged
driver then runs with host access, at the intended fresh paths. No timing sample
is discarded. The derived harness changes only the fixed source root, explicit
generic CPU and hard-linked producer staging to avoid duplicate file blocks;
producer hashes are checked before/after and no producer is modified.

Before benchmarking, the unused experimental Wycheproof corpus is confirmed an
exact duplicate of main, independently archived/extracted by each size/hash and
closing originals, then omitted through reversible sparse checkout. Its archive
SHA-256 is `ab14a6a667252167aaa9728573f083d9e45e8f9212c9d9a18f1a0aa87c3a999c`.
The main corpus and all relevant compiler/lifetime tests remain. Restore the
experimental corpus through Git before any corpus use. Observed work-folder
usage remains below 3 GB. No installed or root compiler is replaced.

The [pair table](compiler-pairs.tsv), [paired summary](compiler-paired-summary.tsv)
and [raw samples](compiler-samples.tsv) preserve this cohort. The thirteen programme controls, separate calibrated memory/phase runs and
final allocation/frame/coroutine lifecycle gates now pass below.

## Measurement retention and working-storage checkpoint

The 492-file policy/cohort payload is independently streamed and checked by each
extracted size/hash, full consumption and closing originals, archive SHA-256
`3eb4596cdc187106b543873770bf0d05677f161e52b266ebd77e7ea62a65ee4d`.
Five completed caches and three exactly matched producer/output aliases are then
retired; unique normal/unstripped producers and both generated output roles remain.
Restore archived paths for original manifests. A separate closing catalogue records
external LLVM tool versions/binary hashes; those closing values are not presented
as a before/after tool-binary observation. The benchmark's controller, normaliser,
source and producer guards and repeated generated/runtime output checks pass.
Retention is local, not an off-host backup.

Ten additional older benchmark checkouts each contain the same 82-file,
26,263,174-byte unused Wycheproof corpus. Main and all ten originals match the
retained corpus archive by size/hash; independent full extraction and closing
original checks pass before reversible sparse omission. Eight checkouts are
already sparse; the omission pass stops at the next full checkout, then handles
the remaining two explicitly with their restoration policy preserved. All ten
checkouts remain clean; main's corpus passes its closing hash checks. No compiler
source, meaningful test configuration or main test coverage is removed.

The corpus-retention metadata archive is also independently extracted/hash-checked,
SHA-256 `3a88f2db93c0344567f0ce31ba05365ba2d362d1b810a94bd4cdbca1a0ab6c68`.
Original sparse patterns and full-checkout restoration markers are retained.
Restore those corpus paths through Git before replaying historical manifests.
After these retirements, work-folder usage is **2,643,505,152 bytes**. Source promotion and programme/resource/lifecycle completion are recorded below.

## Thirteen programme correctness, runtime and size controls

Prepared fixtures, accepted baseline images and accepted LLVM controls match
three independently verified predecessor archives. All stdlib/scripts and every
LLVM-relevant compiler source file match the accepted shared-search source;
only the ARM64 backend/lifetime helpers and conditional ARM64 cache revision
change. The accepted matching LLVM semantic controls are reused after identity
checks. Thirteen fresh candidate builds and all 39 role executions pass exact
expected stdout and empty stderr, with closing source/producer/archive/controller/
revision/status guards. No existing working image or cache is overwritten.

Ten candidate programmes match accepted code/data under the independently
controlled normaliser. Three change. Fifteen rotating samples of five executions
per role, using actual validated images without compilation during measurement,
produce these paired runtime comparisons:

| Workload | Accepted median seconds | Candidate median seconds | Paired median change | Bootstrap interval |
| --- | ---: | ---: | ---: | --- |
| Numeric arrays | 0.104057 | 0.046693 | **−55.2955%** | [−55.5284%, −54.8382%] |
| Numeric maps | 0.007287 | 0.007269 | −0.7972% | [−1.4692%, +1.8495%] |
| Syntax tool | 0.094800 | 0.095111 | −0.1698% | [−0.6348%, +0.6484%] |

All 135 batches pass. Numeric arrays show a clear gain. No gain is established
for maps or syntax. The short maps interval warrants one higher-batch
confirmation: fifteen samples of twenty executions per role pass all 45 batches,
with paired median **−0.6064%**, interval **[−1.9906%, +0.3221%]**. This resolves
a meaningful-regression concern without claiming a small gain. Separate medians
are 0.005289/0.005234 seconds: longer batches amortise fixed timing overhead,
so these absolute values must not be compared directly with the five-run cohort.
The cohorts are not pooled. Syntax uncertainty already lies within about ±0.7%;
no additional timing is justified. The ten code/data-identical workloads need no
new runtime cohort.

All thirteen direct file sizes remain unchanged. Summed sections are unchanged
for ten workloads and smaller for the three changed programmes:

| Workload | Accepted section bytes | Candidate section bytes | Change |
| --- | ---: | ---: | ---: |
| Numeric arrays | 72,441 | 72,377 | −64 |
| Numeric maps | 73,293 | 73,229 | −64 |
| Syntax tool | 321,893 | 319,929 | −1,964 |

The [full size/RSS table](programme-sizes.tsv) keeps every workload and role
separate. Section sums include zero-filled sections and exclude segment padding
and link-edit metadata. Standalone programme maximum RSS is observed separately
for all 39 images; its page-scale variation is not a heap measurement or a
programme RAM improvement/regression claim. Timed batch maximum RSS includes
the batch process and is also distinct from these standalone observations.

Existing prepared images and the single runtime harness are reused; no permanent
test/controller or per-case compilation is added. Kernel-root/process-tree profiling and final allocation/frame/gzip/coroutine
lifecycle gates are completed below.
Future amd64 can use this compiler-level owning-slot/pure-index lifetime argument,
with its own integer widths, ABI and fallback checks; no amd64 gain is measured.

## Final memory, phase and lifecycle gates

The reused native observer is authenticated against the previous independent
archive, copied unchanged and freshly calibrated. Independent self peaks, a
freed 64 MiB pulse, exclusion of a 128 MiB child, status 23, twenty mapped-region
teardown cases and malformed/missing command rejection pass. Periodic subtree/
component controls pass separately. Fresh/warm target records pass coverage,
monotonicity, count, exit-status and root/wait4 peak-agreement checks.

| Observation | Accepted root RSS bytes | Candidate root RSS bytes | Accepted footprint bytes | Candidate footprint bytes |
| --- | ---: | ---: | ---: | ---: |
| Fresh dependency cache | 891,584,512 | 890,568,704 | 883,704,768 | 882,705,344 |
| Warm dependency cache | 842,579,968 | 841,498,624 | 835,126,208 | 834,110,376 |

These individual diagnostics agree with the small job-RSS difference, not a
substantial RAM saving. Heap bytes/allocation volume remain unavailable. Fresh
periodic tree sums are separately **975,372,288 / 984,416,256 bytes**, with root
samples peaking at **891,584,512 / 809,091,072 bytes**. The candidate periodic
sampler misses about 81 MB of its kernel-maintained root high-water mark. Shared
pages can be counted repeatedly, and shifted observation/child overlap changes
tree sums; the 9 MB sampled-tree increase is recorded, not presented as a proven
RAM regression or hidden behind root figures. No overall RAM-saving claim follows.

Profile output files are 8,922,464 / 8,889,440 bytes; separate section sums are
8,697,304 / 8,654,936 bytes. Each warm output matches its own fresh-role image.
Distinct backend output is expected; all frontend and closing source/controller/
observer/producer/revision/status checks pass.

Separate phase diagnostics record direct emission 21,728 / 18,123 ms, assembler
6,379 / 6,356 ms, reachability 4,948 / 4,912 ms and validation 997 / 997 ms.
Analysis inclusive is 4,420 / 4,374 ms, exclusive 1,972 / 1,949 ms; target source
preparation exclusive is 2,448 / 2,425 ms. Whole phase spans are 54,151 / 49,056 ms.
Nested/path groups overlap; these are remaining-cost diagnostics, not another
independent speed cohort. Emission remains the largest recorded target phase.

Existing allocation and frame/stack-forwarding families pass on both backends.
Stack migration passes debug/none/aggressive on both backends, with call/depth/
worker variations. Gzip passes 14,504 guarded cases per native, LLVM and native-
coroutine configuration. Cancellation/waiter and scoped-owner cancellation pass
both backends with one/four workers and arena size 1,280. Exact expected stdout,
empty stderr and closing identities pass. Unused Wycheproof corpus files are
excluded explicitly from this new source snapshot; all tested source files remain
covered and main's corpus is retained.

Permanent coverage is limited to two previously missing receiver-replacement
assertions in the existing indexed-list fixture. Accepted/candidate/LLVM builds
pass; existing integer-sort width/boundary coverage passes on candidate and LLVM.
No new permanent fixture/controller is added. Backend source remains exactly the validated `8e5f1ebc` implementation; its main
promotion follows validation retention below.

The 2,285-file programme/runtime/profile/lifecycle/test payload is independently
streamed and checked by every size/hash, full consumption and closing originals,
archive SHA-256 `a8348bf737cfee855d2cb4b397939ae8c7fcbb1fa967706e1d39b8be3b7594c5`.
Only then are six completed caches, thirteen exactly matched image aliases and
78 derived normalisation working files retired. Unique normal/unstripped
producers, profile/workload images, source guards and raw measurements remain.
Both external stack-controller temporary directories are confirmed removed after
success. Restore archived paths before historical manifests; retention is local.

The [fresh resource table](resource-summary.tsv), [fresh/warm kernel table](native-memory-summary.tsv)
and separate [accepted](phases-baseline.txt)/[candidate](phases-candidate.txt)
phase traces preserve these measurements. Main's regression-test checkpoint is
`e83d84d5`. All acceptance gates pass, including the exact-source rebuild on main below.

## Fixed entry frames and main acceptance

Existing old/new disassembly is authenticated against the retained initial and
measurement archive manifests, with closing identities checked. Each probe has
one aligned fixed entry subtraction and matching stack restoration; no programme
or build is repeated. The [full frame table](stack-frames.tsv) records fifteen
primitive/fallback functions and the actual new-generated byte-copy helper.

Eligible owned integer reads shrink **208 → 144 frame bytes**, and signed/unsigned
index functions **192 → 128 bytes**. Actual copyStringBytes shrinks **336 → 272
bytes**. Borrowed/field/temporary/replacement fallbacks retain their entry-frame
sizes. These are per-function fixed allocations, not a whole-programme peak-stack
or heap estimate. This is separate from instruction bytes and RSS.

The exact validated compiler/stdlib source builds fresh from main with generic
ARM64/neon, balanced policy, full static libraries, one worker/shard and fresh
cache contents. The useful unstripped compiler is **9,635,808 bytes**, SHA-256
`c92921a24b8225a7137fb68ad02f50492016dd285f3f204a104efafa791b1764`.
Its frontend fixture and both-backend strings (135 checks each) and expanded
indexed-list families pass. Closing source/producer/driver/revision/worktree
guards pass. Root and installed compiler binaries are untouched.

The implementation is accepted for its 9.04% paired compiler-time reduction,
55.30% numeric-array runtime reduction, smaller file/section/fixed-frame costs,
and no demonstrated workload runtime regression. Root-memory differences remain
small; sampled tree figures are reported separately and no overall RAM saving
is claimed. Generic ARM64 stays the default. There is no public language/runtime
ABI, floating-point lowering, allocator-limit or reference-policy change. Backend
cache revision v21 invalidates changed generated output.

Fresh CPU attribution should select the next bounded emission/processing change
from the remaining costs. Do not infer a new hotspot solely from these diagnostic
phase spans, revive REV/MADD, or introduce virtual expression allocation or
ownership-effect summaries. Future amd64 retains the same lifetime-proof lead
with its own scope, ABI and integer-load validation.

Accepted on main as **`5b800207`**. The 51-file promotion/frame payload is
independently extracted and checked by every size/hash, full consumption and
closing originals, archive SHA-256
`bf81c1f518646f3e9875af5e9c0cf90728e0b2114477950c94ccad8b5a0739bc`.
Only the completed promotion cache is then retired. The fresh useful unstripped
main compiler, normal candidate and all useful predecessors remain. Restore
cache paths for older manifests. Retention is local, not an off-host backup.
