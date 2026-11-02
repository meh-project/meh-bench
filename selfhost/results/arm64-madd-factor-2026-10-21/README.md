# ARM64 MADD factor materialisation experiment

Experimental; not promoted to main. This isolated step removes the extra
x0-to-x10 factor copy in the existing signed64 local-times-literal-plus-local
selector. It calls the existing destination-register constant helper directly.
Operand matching, evaluation order, local loads and floating-point lowering are
unchanged. Cache revision advances from v16 to v17. New materialisation is gated
by optimiseMachine; restricted modes retain the old path, and UBSan retains its
checked fallback. No ABI, storage or allocator-limit change is introduced.

A fresh static compiler built by the verified single-bit predecessor passes all
source, compiler, tool, revision and worktree closing guards. The existing
immediate/compound family passes direct and LLVM semantics, using its original
three builds. A scoped step oracle replaces the weaker object-wide factor
assertion: it checks the factor in x10, MADD and absence of the redundant copy.
Original remainder staging, frame, comparison and call-argument checks remain.
No new fixture or permanent test entrypoint is added.

All nine existing-fixture object controls pass: predecessor, balanced, size,
none, debug, undefined, debug-info, Cortex-A76 and legacy. Generic is the default;
A76 is functional assembly evidence only. Balanced fixture text changes from
576 to 572 bytes; object size changes from 1,336 to 1,328 bytes. This is one
instruction in a focused object, not an executable-size or performance claim.
The 110-file correctness archive was extracted and every checksum verified;
the omitted compiler payload's size and hash are retained.

Three-generation static self-host verification and all thirteen affected broader
correctness families pass. Both the seven-pair compiler comparison and the
independent fifteen-pair extension are inconclusive. The source stays
experimental; programme measurements remain incomplete. No throughput, programme
runtime, practical memory or release acceptance claim is made. Earlier add/sub,
zero-branch and bit-branch experiments remain separately unpromoted.

Future amd64 idea, inferred from the pinned MIR pattern/legality review retained
with the predecessor: materialise constants into their eventual operand register
when register constraints permit, avoiding a copy. Confirm x86 immediate forms,
register ties, flags and displacement legality independently; ARM64 MADD has no
general amd64 equivalent. Leave LLVM's own combining to LLVM; this change concerns
Meh's direct lowering and does not implement amd64 selection.

## Three-generation static self-host verification

Three fresh static compiler generations pass at the same active stage-cache
pathname, with fresh contents between generations. Normalised second and third
executables have identical content. Source, input compiler, tools, revision,
worktree status and dirty-diff closing guards pass. The observed 101/100/100
seconds are correctness-run observations, not ordinary throughput samples.
The 25-file archive was extracted and every checksum verified; all three omitted
compiler-image identities are retained. Generic ARM64/neon is used.
Measured costs remain pending; this is not promotion.

## Completed affected correctness checks

All thirteen affected families pass with the actual third-generation compiler,
including closing source, fixture, controller, tool, library, revision and status
checks. Coverage includes scalar/branch/loop semantics, allocation and frame
policies, UBSan and ASan, shared C ABIs on direct and LLVM, interface-library ABI,
closure adapters, profiling callbacks, coroutine calls and lexical scopes,
stack migration and cancellation, and both gzip core backends with their shared
helper matrix. Expected overflow traps are successful UBSan controls.

The 44-file wider archive was extracted and every checksum verified. Repeated
gzip helper success lines represent different backend/implementation rows,
retained once each. The immediate/compound focused family was not added again
to this broader bundle. No new fixture or permanent test entrypoint is added.
This closes correctness verification for the factor step; ordinary compiler
throughput, programme costs, sizes and separate profiling remain required before
promotion. The next measurement compares the verified v16 and v17 producers.

## Seven paired complete compiler builds

All sixteen observations and closing source, producer, tool, revision and status
checks pass. The verified single-bit v16 third-generation predecessor and MADD
factor v17 third-generation candidate compile the same frozen main compiler input
and stdlib. Balanced/generic/neon and full static libraries are used; generic is
selected through the verified CLI default, without an explicit CPU flag. Tracing,
allocator counters and process-tree sampling are disabled. Each role has separate
dependency contents at the same active cache/output pathname. Filesystem caches
are retained; initial dependency-cache observations are not physical cold-cache
measurements. Per-role normalised image, generated-compiler semantic/coroutine
and runtime-object checks pass. These are ordinary throughput samples.

| Pair | First builder | Predecessor seconds | Candidate seconds |
| --- | --- | ---: | ---: |
| 1 | predecessor | 92.22 | 90.23 |
| 2 | candidate | 89.81 | 89.73 |
| 3 | predecessor | 89.56 | 90.37 |
| 4 | candidate | 89.75 | 90.12 |
| 5 | predecessor | 89.96 | 89.72 |
| 6 | candidate | 89.50 | 88.78 |
| 7 | predecessor | 89.71 | 89.94 |

The median paired wall-time change is -0.089076940%, with a 10,000-resample
95% interval of [-0.804469274%, +0.412256267%]. This does not establish a gain,
slowdown or strict equivalence. Unpaired medians are 89.75/89.94 seconds; they
are a different statistic from the paired median. All observations remain,
including slower candidate pairs 3, 4 and 7 and the larger first-pair spread.
This unresolved comparison triggered the independent fifteen-pair extension
below; the seven-pair cohort remains separate, without pooling.

Initial observations are 102.54/102.70 seconds and 972,357,632/972,390,400 bytes
of job peak RSS. Warm median job peak RSS is 925,122,560/925,106,176 bytes, a
16,384-byte difference that does not establish a practical RAM reduction. Job
peak RSS is not sampled compiler/tree residency, live stack or heap-byte usage.
All generated compiler files are 11,580,832 bytes; equal file size does not prove
byte identity, equal loaded sections or equal frames. Separate programme,
section and profiling evidence remains required.

The 213-file compiler archive was extracted and every checksum verified, with
all sixteen exact ordered observations and omitted image identities retained.
The original CPU/decode baseline and earlier LLVM/workload references remain in
the predecessor reports; no cohorts are pooled or relabelled. The source remains
experimental. The adjacent next-selection review records additional local-home,
scratch, type and non-overflow oracle constraints, plus future amd64 inferences;
no broader MADD/MSUB matcher is implemented by this checkpoint.

## Fifteen paired complete compiler builds

The independent extension passes all thirty-two ordered observations and closing
source, producer, tool, library, revision and worktree checks. It uses the same
policy as the seven-pair cohort, with a fresh cohort cache and output pathname.
The initial dependency-cache observations remain separate, and the two cohorts
are not pooled. Tracing, counters and process-tree sampling remain disabled.

| Pair | First builder | Predecessor seconds | Candidate seconds |
| --- | --- | ---: | ---: |
| 1 | predecessor | 90.96 | 91.47 |
| 2 | candidate | 90.48 | 90.00 |
| 3 | predecessor | 90.00 | 91.23 |
| 4 | candidate | 89.77 | 89.57 |
| 5 | predecessor | 89.19 | 90.97 |
| 6 | candidate | 98.71 | 91.25 |
| 7 | predecessor | 94.16 | 89.73 |
| 8 | candidate | 88.99 | 89.90 |
| 9 | predecessor | 89.71 | 93.78 |
| 10 | candidate | 91.56 | 91.26 |
| 11 | predecessor | 94.05 | 92.86 |
| 12 | candidate | 92.69 | 95.42 |
| 13 | predecessor | 90.76 | 90.56 |
| 14 | candidate | 96.12 | 94.30 |
| 15 | predecessor | 95.08 | 96.31 |

The median paired wall-time change is -0.220361393%, with a 10,000-resample
95% interval of [-1.265284423%, +1.293647455%]. This establishes neither a gain
nor a slowdown, and does not establish strict equivalence. Unpaired medians are
90.96/91.25 seconds, a different statistic. Candidate-slower pairs 1, 3, 5, 8,
9, 12 and 15 remain visible; no observation is trimmed. The slower predecessor
observations in pairs 6 and 7 also remain, without an assumed explanation.

Initial observations are 103.74/103.79 seconds, both with job peak RSS of
972,374,016 bytes. Warm median job peak RSS is 925,122,560/925,106,176 bytes;
the 16,384-byte difference is not a practical RAM reduction. The pair-six
predecessor observation has job peak RSS of 845,545,472 bytes and is retained
without attributing the lower value to the compiler change. Job RSS is not
compiler/process-tree residency or heap usage. Every generated compiler file is
11,580,832 bytes; this does not prove byte or loaded-section equality.

The 357-file confirmation archive was extracted and every checksum verified,
including all thirty-two exact ordered rows and omitted image identities.
Correctness holds, but the measurements do not justify promoting this step.
Programme runtime/RSS/sections/frame measurements remain incomplete, so this
checkpoint is not full performance acceptance. Following the user's revised
priority, defer further small selection changes and this step's remaining
performance work while validating the profiler and finding larger shared
frontend or direct ARM64 costs. Do not launch another timing extension merely
to seek a favourable result. LLVM-specific optimisation is a lower priority.
