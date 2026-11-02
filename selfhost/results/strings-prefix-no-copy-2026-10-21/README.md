# Compare prefixes without temporary byte lists

Experimental source `20886090` makes `strings.HasPrefix` compare guarded string
bytes directly, following the current `HasSuffix` implementation. It checks the
pattern length before indexing, preserves byte semantics and returns true for
empty patterns. It removes the two temporary `strbytes` conversions without
changing the runtime ABI, floating-point lowering or backend cache revision v20.
Normal source cache fingerprints cover the changed stdlib implementation.
The change is accepted after the fifteen-pair compiler comparison, programme
controls, correctness gates and resolved assembler sampling observation below.
The exact validated source also passes a fresh main build and both-backend
strings tests before committing it on main.

The calibrated post-register-field profile attributed 3.693% inclusive root CPU
to HasPrefix, including frame/local-home guards. That identifies a bounded lead,
not a predicted speed-up. The separate assembly-piece and deferred-Writefile
experiments are excluded. Compare against the accepted signature-index compiler.

## Focused correctness and test reuse

The existing strings family passes direct ARM64 and LLVM, **132 checks each**.
One row in its existing boundary helper adds the missing positive arbitrary
high-byte prefix direction; the helper also checks suffix behaviour. Empty and
default-empty values, embedded NUL, UTF-8, longer patterns and mismatches retain
their existing coverage. No permanent fixture or controller is added.

One temporary augmented copy of that fixture compares the candidate predicate
with the actual previous body extracted from `3d4e195e`, without reimplementing
the oracle. Both backend builds cover all **65,536 single-byte pairs**, plus
**1,268 multi-byte length/mismatch comparisons** across lengths 0, 1, 2, 7, 8, 9,
15, 16, 17, 31, 32, 33, 63, 64, 65 and 255. Failures identify byte values or
length/mismatch positions. Source, fixture, helper, producer, revision and worktree
guards pass. The temporary oracle adds two summary assertions to each build;
there is no build per case.

The first temporary driver invocation used a relative script path, which its
post-directory-change hash step could not resolve; no build ran. Two temporary
oracle syntax/type errors (loop syntax and integer formatting) were corrected
before the passing builds. The failed diagnostics are preserved separately;
these were test preparation errors, not candidate regressions.

The retained current production unstripped producer is 9,684,752 bytes, SHA-256
`ab717534d209e6b0603c9a379a912f0ff3b8d95b646ad4e121908718a074e193`.
The focused archive contains **30 payload files**, independently extracted with
all payload and closing original hashes verified, SHA-256
`6dd3a7ce6b0cf11b141af886c0e29fbf7e8b03e84db72412222910faa1649137`.
Only then were completed focused caches and verification extraction removed;
restore archived paths before rerunning old manifests. Verification use was
2,818,844 KiB (about 2.886 GB), below 3 GB. This is local retention, not an off-host
backup. The self-host gate follows; ordinary measurement remains pending.

For future amd64, direct immutable-byte access can remove the same library-level
allocations without duplicating LLVM optimisation. No amd64 or physical
Cortex-A76 gain is measured here.

## Self-host checkpoint

Three fresh static generations pass, using generic ARM64/neon, optimisation level
2, one worker/shard and a consistent active cache pathname. Both first/second and
second/third normalised content comparisons pass, as does the fresh frontend
fixture. Closing source, producer, driver and revision guards pass. Diagnostic
walls of 62/64/65 seconds are excluded from throughput claims. The normal
candidate is **8,904,944 bytes**, unchanged from its predecessor, SHA-256
`87c3b696a43cfab01d94441998ecbe33972dca04aa84335e2cad33a3ccbe430f`.

Each completed stage cache was separately archived, independently extracted and
fully hash-verified against its originals before cache/extraction removal. The
remaining self-host evidence, all three images and logs were separately archived
and verified; SHA-256
`dc046587e57363a64a3300f4c2fcf2dd8ba37ed9afe094aea3fcab716b503dfc`.
Cache archive hashes are recorded with the local raw evidence. Verification
peaked at 2,886,744 KiB (about 2.956 GB), below 3 GB. All stage images and useful
producers remain; restore caches from their separate archives before rerunning
original input manifests. This retention checkpoint does not establish a
speed-up or production promotion.

Six exact owned compiler-image copies from the completed buffer experiment were
independently extracted from its verified correctness/measurement archives and
checked against originals and surviving canonical images before removal. This
saved 53,464,288 bytes for the timing cohort, without removing a unique producer,
unstripped image or the sole copy of any output. The
[per-file aliases](previous-image-duplicates.tsv) identify restore locations;
restore copied paths before rerunning older manifests. Complete archives remain.

## Initial seven ordinary pairs

Seven alternating warm compiler-build pairs and two separate initial fresh-cache
observations pass all normalised-output, runtime-object repeatability, frontend
and closing source/tool/producer/revision/worktree checks. Both normal-policy
producers compile the same frozen `20886090` input with generic default CPU/neon,
balanced optimisation, full static runtime/stdlib and one worker/shard. Active
cache, output and bounded TMPDIR paths are identical across roles. No profiling
or concurrent build runs. These paths differ from historical cohorts; do not
multiply separate phase percentages into a cumulative speed-up.

| Pair | Predecessor seconds | Candidate seconds | Paired change |
| --- | ---: | ---: | ---: |
| 1 | 49.35 | 46.51 | −5.755% |
| 2 | 45.23 | 48.22 | +6.611% |
| 3 | 45.08 | 45.93 | +1.886% |
| 4 | 48.84 | 46.89 | −3.993% |
| 5 | 45.73 | 44.55 | −2.580% |
| 6 | 49.32 | 46.85 | −5.008% |
| 7 | 47.89 | 45.39 | −5.220% |

Median paired wall change is **−3.9926%**, with 95% paired bootstrap interval
**[−5.2203%, +1.8855%]**, using the established 10,000-resample summariser and
seed 20261019. The separate medians are 47.89/46.51 seconds; their ratio must not
replace the paired statistic. The candidate wins five of seven, but this interval
still includes a slowdown. This is a promising observation, not an accepted gain.
The [individual rows](compiler-pairs-seven.tsv) and
[summary](compiler-paired-summary-seven.tsv) are preserved separately.

Median job peak RSS is **841,859,072 / 841,875,456 bytes** (+16 KiB, effectively
flat). All sixteen normalised output bodies match and files are **8,922,256
bytes**. Fresh dependency-cache observations are excluded from warm statistics:
63.26/61.37 seconds and 890,421,248 bytes peak RSS for both. No heap-byte saving
is established. These outputs use the new stdlib under both producers, so this
comparison measures running the old versus new compiler implementation rather
than old-library versus new-library programme performance.

Preserve all initial sixteen observation rows, resource logs, tables and hashes
in a verified `seven-pair-checkpoint`, then extend the same cohort to **fifteen
total pairs** with unchanged paths/flags/producers/frozen source and the exact
original build/snapshot helper bodies. Verify cached runtime objects before
reuse, explicitly export the original active cache directory and check child
inheritance. There is no new cold observation. This is a bounded extension, not
an independent confirmation cohort. Source remains experimental while it runs;
programme output/runtime and separate profiling gates remain pending.

## Fifteen-pair confirmation

The extension completes all fifteen alternating warm pairs, preserving the
initial sixteen observation/hash rows byte-for-byte. All 32 accepted builds pass
normalised-output equality, runtime-object repeatability, frontend and closing
source/tool/producer/driver/revision/worktree guards. The original cache-directory
environment is explicitly exported and verified in a child shell. No new cold
observations, profiling or concurrent builds are included. This extends the
original cohort across its recorded checkpoint gap, rather than creating an
independent fifteen-pair cohort.

| Warm measure | Predecessor | Candidate | Paired change |
| --- | ---: | ---: | ---: |
| Median full-compiler build | 46.40 s | 45.39 s | −3.9926% |
| Median job peak RSS | 841,859,072 bytes | 841,875,456 bytes | +16 KiB |
| Generated compiler file | 8,922,256 bytes | 8,922,256 bytes | Unchanged |

The median paired wall change has a 95% bootstrap interval of
**[−5.2203%, −1.7563%]**, with the same seeded 10,000-resample summariser.
The candidate wins thirteen of fifteen. This supports a worthwhile compiler
speed gain with effectively unchanged median peak memory and file size. It does
not yet establish programme performance or source promotion. The original seven
results remain separately recorded above. See
[all fifteen pairs](compiler-pairs-fifteen.tsv) and the
[extended summary](compiler-paired-summary-fifteen.tsv). Separate medians must
not replace the paired statistic; cold observations remain excluded.

The measurement archive contains **560 payload files**, independently extracted
and verified against every payload hash and closing original hashes, SHA-256
`b211fca451a059f2168e750da4bae14c9b4ff337268a24ffee223d42a94d012e`.
The two completed role caches were separately archived, extracted and verified
before removal. Verification peaked at 2,919,980 KiB (about 2.990 GB), below 3 GB.
Four exact image copies were then checked against their archived identities and
surviving canonical images before removal, saving 35,654,400 bytes. Unique useful
normal/unstripped producers, one image per output and raw observations remain.
Restore archived cache/copied paths before rerunning original manifests. These
are verified local archives, not off-host backup. Programme output/runtime and
separate profiling gates follow before any production-source decision.

## Programme controls and targeted runtime comparison

All thirteen workloads pass expected output and empty-stderr checks on fresh
candidate direct and fresh LLVM images. The retained predecessor inputs, source
catalogue, original programme images and immediate-predecessor archive identities
are verified before reuse. Every candidate image also matches a fresh build by
the immediate predecessor using the new stdlib **byte-for-byte**. This separates
changed library input from a producer code-generation regression. File sizes are
unchanged for all thirteen; [individual results](programme-results.tsv) retain
the raw inequality with the old-stdlib images rather than hiding it.

All thirteen raw old/new images differ in the generated runtime wrapper cache
key and Mach-O metadata. A separate
[content analysis](programme-content-analysis.tsv) finds that twelve match after
canonicalising only the exact complete runtime-wrapper filename's eight-byte
cache key in `__TEXT,__cstring`, plus established UUID/signature metadata. Other
instructions and data remain compared. The temporary analysis derivative of the
existing object normaliser accepts executable class only; reused C-string/code/
suffix/malformed-range controls pass, and object class is rejected. No production
normaliser, permanent controller or broad text replacement is added. All raw
images and input identities remain available. These twelve do not justify a new
runtime timing cohort or a programme speed claim.

`syntax_tool` has a real additional content change. Its fifteen rotating samples
with five executions per sample compare the retained old-stdlib direct image,
new-stdlib candidate direct image and matching fresh new-stdlib LLVM image.
Every result and closing image/tool/source guard passes. Median paired direct
wall change is **−0.0507%**, interval **[−0.3358%, +0.1576%]**; separate role medians
are 0.093202/0.093054 seconds, with LLVM 0.172504 seconds. This establishes no
meaningful runtime improvement or regression in this workload. See the
[paired summary](programme-runtime-summary.tsv). No compiler rebuild is needed
for those repeated executions.

| `syntax_tool` observation | Predecessor direct | Candidate direct | Matching LLVM |
| --- | ---: | ---: | ---: |
| File bytes | 371,424 | 371,424 | 1,025,424 |
| Loaded section bytes | 322,021 | 321,861 | 981,903 |
| Separate programme peak RSS bytes | 1,753,088 | 1,736,704 | 2,260,992 |

The direct loaded-section total falls by 160 bytes, with unchanged file size.
These programme
RSS values are single separate observations, not a demonstrated RAM reduction or
heap-byte measurement. They are independent of the roughly 842 MB compiler job
peaks. Full [size totals](programme-size-summary.tsv) accompany this report.

The first runtime timing attempt hit a sandbox denial in `/usr/bin/time` while
reading `kern.clockrate`. All five LLVM child executions succeeded, but the time
wrapper failed before accepting any measurement row. That failed batch and log
remain separate. The successful measurement reuses the same prepared images
after identity checks, with host resource-measurement access; it includes no
failed observation or programme rebuild.

The programme/analysis/runtime archive has **757 payload files**, independently
extracted and checked against all payload and closing original hashes, SHA-256
`3e22ad3db49330b821283be456d7b8780f2c133ded401cb18651fa20f7d78899`.
Verification use was 2,896,652 KiB (about 2.966 GB), below 3 GB. Only afterwards
were its completed dependency cache, 78 derived analysis working files and
thirteen exact predecessor-output copies removed. The
[copy aliases](programmes.duplicates.tsv) account for 1,802,464 duplicate bytes;
candidate/LLVM raw images, input identities, controls, observations and useful
producers remain. Restore archived working/cache/copied paths before old manifests.

One older uncompressed CPU XML export was independently extracted from its
unchanged verified archive and matched against its original payload hash before
removal, saving 33,925,102 bytes. The native recording, analysis tables, reusable
producer and full archive remain. The
[retention record](old-profile-export-retention.tsv) identifies the exact restore
member; restore it before rerunning the older reader/input manifests. This makes
room for separate memory/phase profiling without an off-host backup claim.
Allocation/frame and lifecycle controls, followed by profiling, remain pending;
compiler source is still experimental.

## Allocation/frame and lifecycle gate

The existing machine/frame and CFG allocation families pass direct ARM64 and
LLVM with the candidate producer and new stdlib. These exercise prefix-dependent
instruction/operand guards, shared decode facts, frame forwarding, conservative
fallbacks and the existing 64-local/8,192-operation bounds. No duplicate unit
fixture or new permanent controller is introduced.

Stack migration passes debug, unoptimised and aggressive configurations on both
backends, including nested calls, growth, suspension, deeper migration and one-
worker reuse of the existing built images. Gzip stream short copy passes its
14,504 guarded cases in native, LLVM and native-coroutine modes. Cancellation
waiters and scoped-owner cancellation pass both backends at one/four workers with
a 1,280-byte arena. Closing source/controller/producer checks pass. These are
correctness controls, not compilation/runtime speed observations. Separate
memory/phase profiling and verified retention remain before a source decision.

## Separate phase and memory observations

Two fresh-cache and two warm-cache diagnostics complete with the matching normal
producers, frozen input, generic/neon/balanced/full-static flags and one
worker/shard. The read-only native kernel observer and periodic subtree observer
pass fresh controls. These include an independent self-task peak, a freed 64 MiB
pulse, exclusion of a 128 MiB child, status 23, twenty teardown cases and malformed
commands. Canonical producer paths are launched directly and recorded; no copied
producer images or shell exec wrappers are required. Final native PIDs match
periodic discovery in the fresh runs. No benchmark or other build runs alongside
these diagnostics.

| Compiler root observation | Predecessor | Candidate | Difference |
| --- | ---: | ---: | ---: |
| Fresh kernel peak RSS bytes | 890,388,480 | 890,404,864 | +16 KiB |
| Fresh maximum physical footprint bytes | 882,492,352 | 882,492,352 | Unchanged |
| Warm kernel peak RSS bytes | 841,875,456 | 841,891,840 | +16 KiB |
| Warm maximum physical footprint bytes | 834,421,696 | 834,438,080 | +16 KiB |

All four records pass raw sample counts/coverage, monotonic kernel RSS/footprint
maxima, sampled-current coverage, successful status and kernel-root/native-wait4
peak agreement. Fresh native sample counts are 4,940/4,744; warm counts are
3,817/3,584. [Native records](native-memory-summary.tsv) retain the distinctions.
Root memory is effectively flat. No heap-byte or allocation-volume reduction is
established by these kernel/process metrics. Existing telemetry records operation
counts rather than heap bytes, and the CLI does not reach its shutdown report.

Periodic fresh root snapshots reach only 860,405,760/838,778,880 bytes and miss
the native peaks. The [process-tree samples](fresh-process-memory-summary.tsv)
also show maxima of **977,747,968 / 1,008,156,672 bytes**. At those exact tree
samples, compiler RSS is **795,787,264 / 795,803,648 bytes** and external
`llvm-mc` RSS is **181,960,704 / 212,353,024 bytes**. Thus the observed tree
difference is almost entirely the assembler. This is an unresolved component
observation, not evidence of a compiler-root RAM saving or permission to dismiss
a possible cost. Shared pages and missed transient peaks limit periodic sums.
Capture and compare actual assembly inputs/flags and inspect the assembler's
kernel-maintained peak before a promotion decision; reuse the existing assembler
control approach rather than modifying compiler source.

Selected fresh target phase durations, in milliseconds:

| Phase | Predecessor | Candidate |
| --- | ---: | ---: |
| Reachability | 5,343 | 4,958 |
| Validation | 1,055 | 1,006 |
| Direct emission | 24,157 | 22,968 |
| External assembler | 6,554 | 6,604 |
| Native sources | 495 | 545 |
| Linking | 125 | 121 |

These are separate profiling observations, not paired speed claims. Full nested
phase records remain with the raw evidence; event spans and inclusive groups
must not be summed. Both fresh output files are 8,922,256 bytes with 8,691,416
loaded-section bytes, and their normalised contents match. Warm output contents
match their fresh references. Closing source/tool/producer/revision/worktree
checks pass. Profiling/extra-check retention and the assembler observation still
need completion before source promotion; `20886090` remains experimental.

## Resolve the assembler sampling observation

The existing assembler capture/control approach is reused against the current
producers and frozen input. Both captures use the original active profile cache
and output paths, identical generic/neon/balanced/full-static flags and one
worker/shard. The actual assembly is **47,298,584 bytes**, with equal SHA-256
digests and equal assembler flags. Both complete build outputs match the original
profile content references. Captures and controls run serially.

Direct child kernel peak measurements are **212,746,240 / 212,140,032 bytes**.
The earlier baseline periodic value of 181,960,704 bytes therefore missed the
assembler's peak. Fifteen alternating standalone control pairs replay the same
current source/flags through the same real assembler and fixed input/output
paths. All thirty objects are byte-identical; kernel peaks range from
**211,861,504 to 213,729,280 bytes**. The
[control table](assembler-controls.tsv) retains both labels, which intentionally
select identical inputs and do not establish a compiler throughput difference.
These controls resolve the sampled assembler discrepancy. Compiler root peaks
remain effectively flat; no exact aggregate physical-memory or heap-byte claim
is inferred from process-tree snapshots.

The first capture completed, then its strict cache guard stopped on the expected
project-stamp update from using a capturing assembler. Runtime sources/objects
and the compiled artifact remained identical. The original/captured stamp is
retained; only that exact stamp may differ, and restoring it must make every
cache payload and filename match before cleanup. Recovery-path manifest naming,
hidden-directory enumeration and generated argument-parser errors stopped before
any additional capture or accepted control pair. Failed drivers/diagnostics are
preserved. The corrected driver reuses the completed baseline capture; it does
not rebuild it or discard a memory observation. Final output, source, producer,
tool, revision, cache and object guards pass.

The existing symbol-bearing predecessor and current object also expose the
scoped `HasPrefix` prologues. Its frame changes **304 → 240 bytes**, and its
instruction text **632 → 472 bytes**. This
[local frame/code comparison](prefix-frame-summary.tsv) is independent of whole
compiler RSS and programme file-size measures; no general stack reduction is
claimed.

The profiling/lifecycle archive contains **242 payload files**, independently
extracted and verified with closing original hashes, SHA-256
`ca3dcca092753eb1902ff588bbeead3ea591aec7ad44329be7e103e4859e33db`.
Resource caches were separately archived and verified before removal. Only exact
[profile-output copies](profiling.duplicates.tsv), completed extra-check caches
and verification extraction were removed afterwards. A second old uncompressed
CPU XML export was independently extracted and checked before removing its
28,661,464 duplicate bytes; its native recording, tables, reusable producer and
unchanged complete archive remain. The
[restore record](register-profile-export-retention.tsv) identifies that member.

The assembler archive contains **119 payload files plus two manifests**, SHA-256
`64c1ebe4cd9e2e4ab56f251fa037d8bbf0a4aa614318fee2bb02e4b3ca7f5adf`.
Independent streaming extraction verifies every file's size/digest, full stream
consumption and closing original hashes without materialising another large
assembly copy. Only then were completed raw assembly/object working files and
an exact profile-output copy removed. The current assembly also remains as a
verified gzip. All raw measurements, frame disassembly, useful producers and
archives remain; restore archived working paths before original input manifests.
Retention remains local, below 3 GB, with no off-host backup claim.

## Main acceptance

The stdlib predicate and one high-byte boundary row staged on main exactly match
validated `20886090`; compiler source outside that stdlib function is unchanged.
A fresh generic/neon/balanced/full-static unstripped main compiler passes the
frontend fixture and the complete strings family on direct ARM64 and LLVM,
**132 checks each**. Closing source/driver/producer/revision/worktree checks pass.
No installed or root compiler image was replaced. The backend revision remains
v20 because normal changed-stdlib source fingerprints cover the output change.

The useful unstripped main producer remains **9,684,752 bytes**, unchanged in
file size from its symbol-bearing predecessor, SHA-256
`e4c3f0f2ce7364ff30ddf5c6db45d42d88da9c942f1e56274d9499e672caa7ad`.
Keep that policy separate from the normal self-host image (8,904,944 bytes) and
fixed-input full-runtime comparison outputs (8,922,256 bytes). The unstripped
image remains available for the next calibrated CPU recording.

Source promotion is committed on main as **`fd5a3146`**. The promotion archive
contains **37 payload files**, independently extracted and verified with closing
original checks, SHA-256
`2e77024881265455b3e4fdb4ed5667ae44c27eb7bab7987fc6bc03603021ca9f`.
Only its completed build cache and verification extraction were removed. The
unstripped image, exact source patch/commit, semantic logs and archive remain.
Verification use was 2,896,816 KiB (about 2.966 GB); post-cleanup use is
2,857,300 KiB (about 2.926 GB). The
[phase archive catalogue](phase-archives.sha256) records all fourteen local archive
identities, rechecked after completion. Restore archived paths before rerunning
their original manifests. The fresh compiler is retained in the evidence folder.

Accept the **3.99% median paired compiler speed improvement**, effectively flat
compiler peak RSS, unchanged programme file sizes and no meaningful runtime
regression in the one content-changed workload. Do not combine this with the
unpromoted assembly-buffer or Writefile variants. A new calibrated CPU recording
should choose the next bounded change; short-pattern IndexOf copying is a lead,
not a measured follow-on gain. The same source-level allocation removal is
applicable to future amd64, without an amd64 performance claim.
