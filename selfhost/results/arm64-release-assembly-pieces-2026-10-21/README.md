# Release compiler assembly pieces after their join

Experimental source `6a29efa6` assigns the compiler-private `sourcePieces` list
to nil immediately after `Join` produces the complete source string. The source
list has no later read. Strings are immutable, and the current Join builds an
independently owned result through a separate byte buffer; releasing the list
does not alter that result. State-held aliases retain their own references.
This changes temporary-buffer lifetime, not emitted assembly selection, runtime
ownership rules, public syntax nodes, cache revision v20 or the runtime ABI.
The fifteen-pair extension confirms a small peak-memory saving, with no clear
compilation speed benefit. Source remains experimental; it is not promoted.

The [deferred-write experiment](../writefile-deferred-copies-2026-10-21/README.md)
showed only about 0.25% lower whole-compiler kernel peaks, so its library change
remains isolated. This candidate starts from main with the original Writefile
implementation and the accepted signature index; it does not combine experiments.
The retained assembly pieces and later full-source construction provide a
separate memory hypothesis. Their byte lengths are not measured RSS savings;
allocator size classes, aliases and other peaks may limit the benefit.

## Focused prerequisite

The existing strpkg family passes direct ARM64 and LLVM, **130 checks each**.
One added assertion covers a previously untested lifetime: Join output built
from heap-backed input strings remains correct after releasing the source list
and allocating further string storage. It extends the current fixture without
a new test controller. This supports the underlying ownership assumption, not
full equivalence of the compiler transformation. Closing source/fixture/helper/
producer/driver identity checks pass.

The producer is the retained unstripped signature-index main compiler, SHA-256
`ab717534d209e6b0603c9a379a912f0ff3b8d95b646ad4e121908718a074e193`.
Three fresh static generations pass with generic ARM64/neon, optimisation level
2, one worker/shard and one consistent active cache pathname. Both first/second
and second/third normalised images match; the third generation passes the frontend
fixture. Closing source/tool/producer/revision checks pass. Diagnostic timings
are retained separately and do not establish a speed-up. The normal candidate
producer is 8,904,944 bytes, identical in size to its immediate predecessor,
SHA-256 `9ac8593a6e83ba26435d54c25a6da4f712193763edd17e761db927280f1145b2`.

Fresh/warm resource screens, programme/lifecycle controls and ordinary build
pairs pass as recorded below. The final decision follows the initial results.

This new worktree initially excludes unrelated benchmark corpora, while retaining
self-host scripts and the required performance median helper. Reference worktrees
and fixture identities are unchanged. All builds/tests are serial. Raw evidence
is under the ignored work folder; retention checkpoints are recorded below.

For future amd64, shortening private assembly-buffer lifetime is reusable if
its join result owns its bytes. Direct object output can eventually remove
assembly materialisation, but remains a separate architecture-module/object-
writer phase. No amd64 performance claim is established here.

## Exploratory resource and output controls

Two fresh-dependency-cache and two warm-dependency-cache diagnostics compare the
matching normal signature-index predecessor against this candidate, compiling
the same frozen candidate compiler input and unchanged stdlib. Both use generic
ARM64/neon, balanced optimisation, full static runtime/stdlib, one worker/shard
and identical active cache/output paths. Warm runs reuse their verified role
caches. The read-only native kernel-peak observer and periodic subtree observer
pass their controls; source/binary/control identities are checked before reuse.
No concurrent build or benchmark runs. These are diagnostic observations,
separate from the ordinary paired timing cohort still required for acceptance.

| Cache policy | Predecessor root kernel peak bytes | Candidate root kernel peak bytes | Observed reduction |
| --- | ---: | ---: | ---: |
| Fresh dependencies | 890,568,704 | 877,510,656 | 13,058,048 bytes / 1.4663% |
| Warm dependencies | 841,924,608 | 828,882,944 | 13,041,664 bytes / 1.5490% |

Kernel maximum physical footprints are 882,656,192/869,598,144 bytes fresh and
834,470,848/821,429,184 warm. All four root maxima equal native wait4 job maxima;
raw row counts and monotonic kernel maxima pass checks. Periodic snapshots miss
spikes and do not establish the memory reduction. No heap-byte/allocation-volume
measurement is available. Matching normalised outputs, fresh frontend checks,
warm/cold output equality and closing source/tool/producer/revision guards pass.
Fresh-profile files are 8,922,256 bytes, loaded sections 8,692,167 bytes for both
producers. Diagnostic walls 59.77/59.23 seconds do not establish a speed-up.

Thirteen freshly compiled candidate workload images are byte-identical to the
verified immediate predecessor images and original compatible references.
Reuse checks validate the predecessor producer, the previous complete archive
and archived payload manifest, all thirteen predecessor image hashes, original
fixtures/prepared inputs/all retained reference images/source catalogue, and the
unchanged current stdlib. All 26 candidate/retained-LLVM semantic executions pass
expected output and empty stderr; closing identities pass. Existing instruction,
section and stack-frame layout therefore stays unchanged in these programme
images. No new programme runtime/RSS timing cohort is claimed for identical code.

Existing stack migration passes debug, unoptimised and aggressive configurations
on both backends. Gzip stream short copy passes 14,504 guarded cases each in
native, LLVM and native-coroutine modes. Cancellation waiters and scoped-owner
cancellation pass both backends with one/four workers and a 1,280-byte arena.
Closing source/controller/producer identities pass. No repeated allocation-unit
build or new permanent lifecycle controller was needed for this buffer-only
change. Seven alternating ordinary full-compiler pairs, verified retention and
any source promotion remain pending.

## Retention preparation

Sixteen exact owned image duplicates across four completed phases were checked
against their recorded complete archive identities, independently extracted one
at a time and compared with both originals and surviving canonical images before
removal. This saved 142,685,952 bytes without removing a unique useful producer,
unstripped image or the sole copy of any output. Per-file records accompany this
report. Complete archives and canonical images remain; restore removed copied
paths before rerunning older input manifests. This makes room for independent
verification below 3 GB, not an off-host backup or a new performance result.

Two additional copied producer images from the deferred-write phase were also
independently extracted and checked against the complete archive, originals and
surviving canonical normal producers before removal, saving 17,809,888 bytes.
Unique useful producers remain. Together with the recorded sixteen duplicates,
this left room for complete verification under the 3 GB limit.

The pre-timing correctness/resource archive contains **429 payload files**.
Independent extraction, every payload hash and closing originals checks pass,
SHA-256 `2ac41a7df883bcf1812cf7551f4758d8bb96924030e9feb34bc508d774317dc5`.
Only then were ten completed dependency caches and the verification extraction
removed. Images/producers, raw measurements, fixtures/controls and the complete
archive remain. Recorded extraction use was 2,903,564 KiB (about 2.973 GB), below
3 GB; post-cleanup use is 2,697,720 KiB. Restore archived cache paths before
rerunning old manifests. Retention is local, not an off-host backup. Seven
ordinary build pairs follow this checkpoint; source remains experimental.

## Initial seven ordinary pairs and bounded extension

All seven alternating warm pairs and two separate initial fresh-dependency-cache
observations pass output/runtime-object/frontend and closing source/tool/producer/
revision/status checks. Both normal-policy producers compile the same frozen
candidate input with generic default CPU/neon/balanced/full static runtime and
stdlib, one worker/shard, no profiling or concurrent builds. Both use the same
bounded task TMPDIR. That temporary pathname differs from older phase cohorts,
so do not combine their times into a cumulative claim.

| Pair | Predecessor seconds | Candidate seconds | Paired change |
| --- | ---: | ---: | ---: |
| 1 | 46.63 | 47.61 | +2.102% |
| 2 | 45.83 | 45.79 | −0.087% |
| 3 | 46.15 | 44.67 | −3.207% |
| 4 | 44.70 | 44.59 | −0.246% |
| 5 | 45.07 | 45.99 | +2.041% |
| 6 | 46.30 | 46.76 | +0.994% |
| 7 | 46.54 | 46.93 | +0.838% |

The initial median paired wall change is **+0.837988827%**, 95% paired bootstrap
interval **[−0.246085011%, +2.041269137%]**, using the established summariser,
10,000 resamples and seed 20261019. Separate medians are 46.15/45.99 seconds;
the ratio of those medians must not replace the paired statistic. Median job
peak RSS is **841,924,608 / 828,882,944 bytes**, a 13,041,664-byte (1.5490%)
reduction. All sixteen normalised outputs match and are 8,922,256 bytes. Initial
fresh-cache observations, excluded from warm statistics, are 57.87/60.43 seconds
and 890,568,704/877,510,656 bytes peak RSS.

The RAM result is consistent, but compilation cost is unresolved. Leave source
experimental and extend the same cohort to **fifteen total pairs**. Preserve the
original sixteen observation rows, resources, summary tables and identities in
`seven-pair-checkpoint`; copy verification precedes extension. Reuse the exact
original build/snapshot helper bodies and unchanged producers, frozen sources,
flags, cache/output/TMPDIR paths. Validate cached runtime-object hashes before
reuse, alternate order for pairs 8–15, and verify the original seven rows remain
unchanged. This is an extension with a recorded verification gap, not an
independent confirmation cohort. Report both initial and extended results.

The first extension attempt omitted the exported cache-directory environment
variable. Its pair-8 candidate build used the default user cache and failed the
normalised-output equality guard before appending any observation. The failed
executable, resources, frontend result and build log are preserved. Original
sixteen samples and hashes remain byte-identical; the original candidate cache
objects match the cold hashes and were restored to their role path. A corrected
driver explicitly exports the original active cache path and verifies child-
process inheritance before building. The corrected pair 8 passes all original
output/runtime guards. The failed setup is excluded from the measured cohort.

The strings lifetime assertion is independently kept on main after its already
completed direct/LLVM validation against the unchanged stdlib. The main fixture
exactly matches the validated fixture. No compiler-buffer source is promoted by
that test-only checkpoint; it is independent of the compiler-buffer decision.

## Fifteen-pair result and decision

All fifteen alternating warm pairs complete, preserving the initial sixteen
observation and normalised-hash rows byte-for-byte. The extension reuses the
original build/snapshot helpers, producers, frozen input, flags and active cache,
output and TMPDIR paths. Runtime-object repeatability, frontend checks and closing
source/tool/producer/driver/revision/status guards pass. All 32 accepted outputs
have the same normalised content and 8,922,256-byte file size. The rejected setup
attempt above contributes no observation. This extends the original cohort across
a recorded verification/setup gap; it is not an independent fifteen-pair cohort.

| Warm statistic | Predecessor | Candidate | Paired change |
| --- | ---: | ---: | ---: |
| Median full-compiler build | 46.30 s | 46.24 s | +0.1772% |
| Median job peak RSS | 841,924,608 bytes | 828,882,944 bytes | −1.5490% |

The median paired wall change has a 95% bootstrap interval of
**[−3.2069%, +2.0413%]**, using the same seeded 10,000-resample summariser.
Individual walls range from 44.70–50.81 seconds for the predecessor and
44.59–48.84 for the candidate. Separate wall medians do not establish a speed-up;
the wider interval after extension leaves timing unresolved. The initial seven
results remain separately recorded above and in their original tables.
[Every pair](compiler-pairs-fifteen.tsv) and the
[extended summary](compiler-paired-summary-fifteen.tsv) accompany this report.
Cold observations remain separate and have not been repeated or pooled.

The consistent saving is **13,041,664 bytes, about 12.44 MiB**, at the median warm
job peak. There is no measured reduction in programme size or programme runtime,
and no heap/allocation-volume claim. This modest compiler-RAM saving does not
establish a gain large enough to justify promotion under the current preference
for substantial improvements. Keep `6a29efa6` on its experimental branch and
retain the current production source. Do not keep extending an inconclusive
small timing comparison. The independently validated Join lifetime assertion
stays on main.

The next bounded CPU lead is the remaining temporary byte-list conversion in
`strings.HasPrefix`, identified in the calibrated profile. Compare a separate
candidate against the current production compiler; do not combine this buffer
experiment or revive the wide/REV comparison. Future amd64 can use the same
source-level idea, without implying measured amd64 benefits.

The separate measurement archive contains **619 payload files**, including all
original and extended raw measurements, checkpoint copies, drivers, runtime
objects and the rejected setup output. Independent extraction, all payload hashes
and closing original hashes pass; archive SHA-256
`284b1b7a77bc9f0b39791a9c713d804f55ae8c24f111d9f1dbbcd18ee94dc994`.
Verification use was 2,862,620 KiB (about 2.931 GB), below the 3 GB limit. After
rechecking the archive and every original/extracted payload, only the two
completed timing dependency caches and the verification extraction were removed.
Restore those archived cache paths before rerunning old input manifests. Unique
images, useful producers and raw measurements remain; the earlier 429-file
correctness/resource archive is unchanged. This is verified local retention,
not an off-host backup.

The later prefix experiment independently extracted and verified six exact copied
compiler images from these archives before removing 53,464,288 duplicate bytes.
All unique useful producers, unstripped images and one canonical image per output
remain. Its [alias table](../strings-prefix-no-copy-2026-10-21/previous-image-duplicates.tsv)
records the removed paths and surviving images. Restore those copied paths before
rerunning the original input manifests.
