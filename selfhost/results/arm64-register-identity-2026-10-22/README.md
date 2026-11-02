# Avoid canonical register parse/format round trips

Main accepts the exact validated source from **`3b1f2566`**: independent fifteen-pair
confirmation shows **2.51% less compiler build time**, with effectively unchanged
RAM and compiler file size. The initial seven pairs remain recorded as inconclusive.
The
[fresh CPU profile](../arm64-cpu-after-member-resolution-2026-10-22/README.md)
attributes 3.47% inclusive root CPU to register-identity conversion, including
1.36% under stack forwarding and 1.32% under used-register collection. These
attributions select a bounded experiment; they do not predict its speedup.

The change adds a canonical decimal-spelling path to the existing pure
identity helper. Valid x/v inputs can return their existing immutable string;
w/d/s/q inputs produce the existing canonical alias without integer parsing or
decimal formatting. The complete predecessor parser remains the fallback.
There is no mutable cache, new object field, public/runtime ABI, allocator limit
or target-selection policy change. Cache remains v21 after strict unchanged-output
verification. Resource/lifecycle and fresh-main gates all pass, as recorded below.

## Initial verification

Two builds, accepted direct and LLVM, compile both actual predecessor/candidate
helper bodies into one temporary oracle. Independent canonical alias expectations
and register-number boundaries are checked alongside **114,934** batched canonical
and exhaustive short ASCII cases, including NUL bytes and unknown banks. Further
rows cover signs, whitespace, octal/hex/binary forms, leading zeros, overflow,
punctuation and special/invalid register names. x31/w31 remain invalid; v31 and
other SIMD aliases remain valid. Original source/controller/producer hashes close.
Reusing those two images with leak instrumentation also passes exact stdout and
zero-leak stderr, checking ownership of returned input strings. No extra build,
permanent fixture, assertion or test entrypoint is added.

A fresh isolated unstripped compiler passes the frontend and existing both-backend
allocation and machine/frame families, retaining boundary/unknown-instruction,
register overlap, SIMD upper-lane, stack-root and conservative fallback behaviour.
Its SHA-256 is
`8cee515673e946d16f8a4be01472e084dcbc0b67c727c456c32bd620476873c6`.
Three fresh full-static generic/neon self-host generations at a fixed active cache
pathname pass both first/second and second/third normalised equality. One
worker/shard; source/producer/controller/revision/status identities close. Rounded
49/48/49-second observations are diagnostic, not a controlled timing cohort.
Normal third-generation producer SHA-256 is
`2c0262fc4c70840a254202409146cb1b084093684627c65192b69e62b18f21c9`,
8,872,208 bytes.

All **thirteen** programme images match the immediate accepted member-resolution
predecessor under the unchanged strict UUID/signature/exact-runtime-wrapper-key
normaliser. All 39 accepted/candidate/reused-LLVM semantic runs pass. Prepared
inputs, retained images and normaliser controls match independently authenticated
archives. All stdlib/scripts/LLVM-emitter inputs are identical; the known ARM64-only
source scope and unchanged cache revision close. Match the accepted stdlib
pathname from the start, including syntax's embedded diagnostic paths; no broader
constant-string masking or corrective rebuild is needed. Byte-identical images
do not warrant another runtime cohort.

## Initial retention and measurement policy

The initial archive has 403 entries including two manifests, SHA-256
`7407cbced47f503cd9de7eac3dd650ffecf80bd9db3b734d124031e375b6a5ab`.
Every payload is independently extracted and checked by size/SHA, full stream
consumption and closing original before six completed caches and 84 derived
normaliser files are retired. All unique normal/unstripped producers, three stage
images, raw workload images and original controllers remain. Local retention only;
restore retired paths for historical manifest replay.

To leave room for build staging, six derived compiler/probe XML exports from
three older CPU runs are independently extracted from authenticated archives and
checked by size/SHA, full consumption and closing originals before retirement.
All native recordings, analysis tables, controls, unique compilers and archives
remain. Restore named archive members before replaying original readers/guards.
The per-file receipt is `.bench-work/evidence/arm64-register-identity/derived-profile-exports.tsv`.
Work-folder usage is now 2,661,933,056 bytes. Require 300 MB headroom for the next
compiler-build cohort and 350 MB for future profiling, including staging margin.

The initial plan calls for seven alternating complete compiler-build pairs against the immediate
predecessor on the same frozen candidate input and fixed cache/output/TMPDIR paths.
Keep initial fresh-cache observations separate; require identical outputs and
runtime-object repeatability. Promote only if the measured benefit clearly
justifies compilation, memory, size and correctness costs. Keep thin or ambiguous
results experimental. Root and installed compiler binaries remain untouched.

Future amd64 can similarly avoid canonical-name round trips after proving its
own subregister aliases and partial-write effects. No amd64 result, virtual
expression allocation, ownership summary or architecture-module integration is
introduced here.

## Seven complete compiler pairs: unresolved

Both producers compile identical frozen `3b1f2566` input, generic/neon/balanced/
full-static with one worker/shard, fixed active cache/output/TMPDIR paths and
independent per-role cache contents. Two fresh-cache observations remain separate.
All sixteen builds, frontend checks, cross/within-role output equality, raw runtime
object repeatability, exact-key runtime normalisation and closing source/tool/
producer/revision/worktree guards pass. No concurrent benchmarks/tests/profiling.

| Warm pair | Order | Accepted seconds | Candidate seconds | Change |
| ---: | --- | ---: | ---: | ---: |
| 1 | accepted → candidate | 39.40 | 41.13 | +4.39% |
| 2 | candidate → accepted | 39.45 | 39.18 | -0.68% |
| 3 | accepted → candidate | 39.81 | 38.74 | -2.69% |
| 4 | candidate → accepted | 38.61 | 39.12 | +1.32% |
| 5 | accepted → candidate | 38.68 | 37.37 | -3.39% |
| 6 | candidate → accepted | 38.22 | 37.27 | -2.49% |
| 7 | accepted → candidate | 38.07 | 37.44 | -1.65% |

Median paired change is **−1.654846336%**, seeded paired-bootstrap interval
**[−2.687766893%, +1.320901321%]**. This does not establish a throughput benefit
or regression. Separate medians are 38.68 / 38.74 seconds; user-time medians
34.94 / 34.48. These medians and paired changes answer different questions and
are both reported. Warm median job peaks are 841,646,080 / 841,662,464 bytes
(+16 KiB, effectively unchanged); they are not root/tree/heap measurements.
Every output remains 8,889,472 bytes. Fresh-cache observations are 50.96 /
52.35 seconds, both 890,617,856-byte job peaks, not physical cold storage.

The summariser is unchanged at
`8c1253d653de0630c8b5b3482020374bb8e59d3cf893bfad7ebff386c8017719`.
See [individual samples](compiler-samples.tsv) and [paired summary](compiler-paired-summary.tsv).
This inconclusive result motivates independent fifteen-pair confirmation before promotion; keep
it separate rather than pool cohorts or discard the slower early samples.
Main's compiler remains unchanged.

The completed seven-pair measurement archive has 212 entries including two
manifests, SHA-256
`a9b4ee68be7efc7a5e366c348cb142d203ac1a4e19ec60bf32305dd765d35773`.
Independent extraction verifies every payload's size/SHA, full consumption and
closing originals before two completed caches, two producer hardlinks and two
exact output duplicates are retired. The canonical balanced image remains at
`compiler-pairs/outputs/candidate`, SHA
`b694dbc01f3d69bb11303dae40dcbb4b79205a5d01063c5862fc17d9db55a494`;
both cold-role outputs and the final image are raw byte-identical. All useful
unique normal/unstripped producers and measurements remain. Original manifests
require restoring retired paths. Local retention only.

The [derived XML export retention table](profile-export-retention.tsv) records
repository-relative original/archive paths, member names, sizes and SHA values.
These six exports remain recoverable from the authenticated archives; native
recordings and analyses are retained. Work-folder usage before confirmation is
2,692,091,904 bytes. The independent fifteen-pair cohort uses fresh cache contents
and its own fixed active path; it is not pooled with these seven samples.

## Independent fifteen-pair confirmation

The separate confirmation passes all 32 complete builds: fresh-cache observations
for each producer, then fifteen alternating warm pairs. Input remains frozen
`3b1f2566`, with generic/neon/balanced/full-static policy and one worker/shard.
Both roles see the same active cache/output/TMPDIR pathname, independently warm
cache contents and the same validation. Every generated compiler and runtime-object
check, frontend check and closing source/tool/producer/revision/status guard passes.
No concurrent build, test or profile. Keep this cohort separate from the first seven.

| Warm pair | Order | Accepted seconds | Candidate seconds | Change |
| ---: | --- | ---: | ---: | ---: |
| 1 | accepted → candidate | 38.43 | 37.58 | -2.21% |
| 2 | candidate → accepted | 38.13 | 38.17 | +0.10% |
| 3 | accepted → candidate | 38.43 | 37.03 | -3.64% |
| 4 | candidate → accepted | 39.33 | 37.84 | -3.79% |
| 5 | accepted → candidate | 38.35 | 37.10 | -3.26% |
| 6 | candidate → accepted | 37.96 | 37.31 | -1.71% |
| 7 | accepted → candidate | 38.22 | 37.26 | -2.51% |
| 8 | candidate → accepted | 39.53 | 37.29 | -5.67% |
| 9 | accepted → candidate | 38.40 | 37.89 | -1.33% |
| 10 | candidate → accepted | 38.24 | 36.52 | -4.50% |
| 11 | accepted → candidate | 38.18 | 38.79 | +1.60% |
| 12 | candidate → accepted | 38.89 | 37.35 | -3.96% |
| 13 | accepted → candidate | 38.81 | 37.46 | -3.48% |
| 14 | candidate → accepted | 38.38 | 37.48 | -2.34% |
| 15 | accepted → candidate | 38.13 | 37.37 | -1.99% |

Median paired change is **−2.511773940%**, seeded paired-bootstrap interval
**[−3.788456649%, −1.712328767%]**. This independent cohort supports a compiler
throughput improvement; it does not erase the original inconclusive result.
Separate wall medians are **38.38 / 37.37 seconds**; user-time medians 34.66 / 33.85.
Warm median job peaks are 841,662,464 / 841,646,080 bytes (−16 KiB, effectively
unchanged). These are not root/tree/heap quantities. All files remain 8,889,472
bytes and code/data content matches. Fresh-cache observations are 52.77 / 48.85
seconds, both 890,634,240-byte job peaks, kept separate from warm measurements.

The unchanged pinned summariser is verified before analysis. See the full
[confirmation samples](compiler-confirmation-samples.tsv) and
[confirmation summary](compiler-confirmation-summary.tsv). The source remains
validated by the separate calibrated phase/root/tree memory and final lifecycle
gates below. No programme-runtime gain or overall RAM saving is claimed.

The 385-entry confirmation archive, including both manifests, has SHA-256
`5a2b87b46b69af1f41b71c73ea8634420fdb5ec1973fa7a43d8cdac39b811a13`.
Independent extraction checks every size/SHA, full consumption and closing
original before two completed caches, two exact output duplicates and two producer
hardlinks are retired. Canonical confirmation output and all useful unique normal/
unstripped producers remain. Restore retired paths for original guards.

Four completed owned experimental checkouts are also archived and retired through
Git, preserving their branches and all canonical compiler producers outside them.
Every materialised tracked file first matches its committed Git blob. No ignored
or untracked file beyond the Git pointer is present. Independent archive extraction
checks every size/SHA and full consumption; closing originals, HEAD, clean status
and branch refs are verified before removal without force. Original sparse patterns
are saved. See [checkout identities and archive hashes](completed-checkouts.tsv).
Restore each preserved branch at its original pathname and restore saved sparse
patterns before historical source-guard replay. No main source or branch is removed.

Work-folder usage after retention is 2,633,662,464 bytes. The prepared native
profiling pipeline now enforces at least **350 MB** staging reserve before any
run. Compiler/runtime correctness and memory acceptance remain required before
promotion. Retention is local, without off-host backup.

## Separate resource and final correctness gates

Fresh kernel observer controls pass independent self peaks, a freed 64 MiB pulse,
exclusion of a 128 MiB child's allocation, exit-status propagation, twenty
mapped-region teardown cases and malformed/missing commands. Periodic process-tree
observer controls pass too. All four compiler records close with monotonic kernel
peaks, full native sample coverage and root/wait4 agreement. Fresh/warm outputs
match within and across roles. These runs are separate from ordinary timing.

| Observation | Accepted bytes | Candidate bytes |
| --- | ---: | ---: |
| Fresh kernel root peak RSS | 890,617,856 | 890,601,472 |
| Fresh kernel root peak physical footprint | 882,770,904 | 882,754,496 |
| Warm kernel root peak RSS | 841,646,080 | 841,662,464 |
| Warm kernel root peak physical footprint | 834,241,472 | 834,241,448 |
| Fresh periodic sampled tree peak | 989,495,296 | 983,973,888 |
| Same-input output file bytes | 8,889,472 | 8,889,472 |
| Same-input loaded section bytes | 8,655,513 | 8,655,513 |

Root RSS and footprint are effectively unchanged. Periodic root samples miss
substantial peaks here; the sampled tree's roughly 5.5 MB lower candidate value
is not a RAM-saving claim. Snapshots can miss spikes and count shared pages twice.
Heap/allocation volume remains unavailable. See [native records](native-memory-summary.tsv)
and [periodic/file/section summary](resource-summary.tsv).

| Fresh diagnostic target phase | Accepted ms | Candidate ms |
| --- | ---: | ---: |
| Source/dependency preparation, exclusive | 2,434 | 2,483 |
| Analysis, inclusive | 4,385 | 4,472 |
| Analysis, exclusive | 1,951 | 1,989 |
| Reachability | 4,611 | 4,837 |
| Validation | 943 | 964 |
| Direct emission | 17,796 | 16,888 |
| External assembler | 6,291 | 6,354 |
| Native sources | 389 | 477 |
| Link | 109 | 117 |

Phase timestamp extents are 48,429 / 48,022 ms, not extra throughput samples;
nested inclusive costs overlap. These individual diagnostics suggest where the
saving occurs, while showing other phase increases separately. The independent
fifteen-pair cohort supports the throughput claim.

The compiler helper itself has a measurable local cost: its fixed entry frame
is **224 → 272 bytes** (+48), and instruction text **1,260 → 2,392 bytes** (+1,132).
Actual old/new unstripped producers and the disassembler identities are checked;
one aligned entry subtraction and matching restorations are verified. These are
function metrics, not whole-compiler peak stack or user-programme frame changes.
All thirteen user-programme images remain identical. See [helper metrics](identity-frame-summary.tsv).
This small compiler-local space cost accompanies the measured throughput saving;
no stack saving is claimed.

Existing allocation and machine/frame families pass on both backends. Stack
migration passes debug/none/aggressive on both backends; 14,504 guarded gzip-copy
cases pass each under native/LLVM/native-coroutine. Cancellation/waiter/scoped-owner
cases pass with one/four workers and 1,280-byte arenas. Temporary stack-test
directories are confirmed removed by their controllers. All sources and tools close.

The existing machine-unit fixture gains one compact parameterised family: all six
register banks through the immediately outside boundary 32, seven general-parser
spellings and invalid forms, including lane suffixes that the identity decoder
must not accept. Actual predecessor and candidate helper sources pass the expanded
fixture on native and LLVM with exact stdout and zero-leak stderr. Existing
frame/forwarding assertions remain. Four builds batch the checks; no new permanent
fixture or test entrypoint. These are previously missing direct alias/parser guards.
Fresh-main verification and promotion follow below.

## Promotion to main

The resource, retained-test and frame archive contains 314 entries including two
manifests, SHA-256
`12c19ffa72b6af5b86bf4a7202e3474cd2b6e30e3dc63385925ac9d0f931eced`.
Independent extraction verifies every size/SHA, full consumption and closing
original before five completed caches and two exact duplicate profile-output
copies are retired. The canonical profile output, all unique producers, all four
retained old/new/native/LLVM unit images and raw controls remain. Restore retired
paths and the relevant frozen source before historical guard replay.

The exact validated compiler/stdlib source builds freshly on main with generic/
neon/balanced/full-static policy, one worker/shard and symbols retained. Frontend
and the expanded existing machine/alias/frame family pass native and LLVM, as
does the independent native SIMD upper-lane control. All source/producer/tool,
revision and worktree closing guards pass. No root or installed binary is replaced.

Fresh main unstripped compiler is **9,635,904 bytes**, unchanged from its immediate
predecessor; SHA-256
`12a875299b207af92b75fe5c28c62ffbe9b23735419e05472ae4147324e866e9`.
The retained normal generic self-host compiler is **8,872,208 bytes**, also
unchanged. These are separate from the fixed-input balanced comparison images.
In matched main builds, loaded section bytes are 8,650,651 → 8,651,798 (+1,147):
text +1,152 and cstring −5. Diagnostic path differences contribute to the latter;
this is not a pure instruction-size estimate. File padding absorbs the change.
Fresh main's helper retains the measured 272-byte entry frame and 598 instructions.
See [main size metrics](main-size-metrics.tsv) and the separate helper metrics above.

The final 37-entry promotion archive, SHA-256
`11d102d747b17a1175ae1ed2a7217c832fe473bb7eb5992a53bee16b5b6b02f6`,
is independently extracted and verified per payload size/SHA, full consumption and
closing original before its completed cache is retired. The unique fresh main
unstripped compiler remains, together with useful predecessors and normal images.
Latest work-folder usage is 2,683,158,528 bytes, below 3 GB. Retention is local.

The measured throughput benefit justifies the small compiler-local frame/text cost;
user-programme images and compiler file sizes remain unchanged, with no overall
RAM-saving claim. Refresh CPU attribution using the fresh main producer before
choosing another change. A source audit identifies possible decoded identity/
epoch reuse, while warning that used-register collection must still account for
opaque instructions, address operands and comments. No deeper cache or allocator
change is promoted here. Future amd64 requires its own alias/partial-write proof.
