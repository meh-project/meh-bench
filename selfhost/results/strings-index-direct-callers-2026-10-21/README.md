# Remove the shared-search forwarding frame

Accepted source (validated as `3fd30c00`) revises the
[unpromoted shared-search prototype](../strings-index-no-copy-2026-10-21/README.md).
Five internal byte-list call sites in Count, SplitN, SplitAfterN and Replace
call `indexOfSequence` directly. The obsolete indexOfBytes forwarding function
is removed. The shared short-needle/Horspool body is byte-identical to
`c40bf5f7`, and every public declaration in the three affected files is unchanged.
Lowercase functions are module-private under the language specification; no
public language/runtime ABI or backend cache revision change is introduced.
The normal stdlib source fingerprint covers these edits.

This addresses the prototype's extra 208-byte wrapper frame. The prototype's
1.73% compile-time result is retained as evidence for that earlier source; it is
not a performance claim for this revision. The corrected implementation is now
accepted on main after the complete gates below.

## Consolidated semantic checks

The existing strings family passes direct ARM64 and LLVM, **135 checks each**.
The same temporary actual-old/new oracle is reused, with ten summary assertions
per backend. It covers 65,536 single-byte pairs, 1,444 string search boundaries,
and **11,552 byte-list offset cases**. Two additional values in the existing
offset table cover minimum/maximum signed 64-bit values; no fixture or compiler
invocation is added per case. Empty/default/nil values, the short/Horspool
threshold, repeated-byte shifts and previous mismatch/length cases remain.
The oracle uses actual predecessor bodies extracted from `30f48803`, with the
actual candidate generic body copied from its source. Closing source/helper/
fixture/producer/revision/status guards pass. No permanent assertion or
controller is added.

The trusted-script fixture passes through interpreted Count with direct generic
byte-list calls and the existing IndexOf host bridge. The compiler mehkfile plan
resolves, and its JSON schema, compiler target and default generic CPU are
checked. Exact expected stdout, empty stderr and closing identities pass.

Focused evidence is independently streamed and verified. The original archive,
SHA-256 `7f09aaf47d4a52948c57453535f6a6235eaf15f86b6ea8491728743e6ebc4326`,
contains removed caches and an initially empty archive-driver log. That log grew
only when the archiver printed its final metadata, after closing checks. The
follow-up 41-file snapshot preserves the final closed log and original complete
archive, SHA-256
`8ebcf9f4e267b842977a7efc8181f4d20072f210b41e5fa65d78711906c42cb5`.
No test or build was repeated for this retention correction. Restore the first
archive's caches and empty log before its original manifest; both snapshots are
retained locally, not as off-host backups.

## Self-host and actual frame checks

Three fresh static generations pass using generic ARM64/neon, balanced policy,
one worker/shard and fresh cache contents at a fixed active pathname. Both
first/second and second/third normalised comparisons pass, as does the frontend
fixture. Diagnostic stage walls are 55/55/56 seconds, excluded from throughput
claims. Closing source/producer/driver/revision guards pass.

The normal candidate is **8,905,056 bytes**, SHA-256
`d986f4168f6474a880e310be5398cd406d02d0e683c58f491b966dc528ca1007`.
It is 80 bytes smaller than the unpromoted prototype and 112 bytes larger than
the accepted normal prefix producer; these are file sizes, not loaded sections
or RAM. Three stage caches were separately archived and independently extracted
and hash-verified before removal. The remaining 17-file self-host payload is
independently archived/extracted and checked, SHA-256
`2615fb10b6700582672b4ae8e1bcb4ba1e821640db22720b0b8092430b138593`.
All stage images and useful predecessors remain. Restore caches for old
manifests; retention is local.

The existing validated script fixture is also compiled natively with symbols by
the fresh third-generation compiler and passes exact output/empty-stderr checks.
Disassembly verifies that Count branches directly to the byte-list algorithm,
and that no old forwarding symbol is emitted:

| Function | Fixed entry frame bytes | Instruction bytes |
| --- | ---: | ---: |
| IndexOf wrapper | 192 | 156 |
| String search algorithm | 304 | 1,756 |
| Byte-list search algorithm | 368 | 1,900 |
| Count | 256 | 460 |

The byte-list algorithm's frame/instruction counts match the prototype's
algorithm. Its additional 208-byte forwarding frame is eliminated. These are
per-function allocations, not whole-programme peak stack measurements. Hidden
secondary/dynamic stack subtraction is rejected.

The first frame analyser expected the explicit `byte` alias from the prototype's
wrapper signature. Direct strbytes callers infer `uint8`, so its private generic
symbol is named accordingly. The recorded symbols demonstrate that distinction;
the source/producer/tool hashes and successful native output are reverified
before completing analysis of the existing binary. No compilation or execution
is repeated. No global type-alias normalisation is attempted.

## Seven rotating comparison triples

Seven serial rotating triples compare the corrected candidate with both the
accepted prefix compiler and its immediate unpromoted prototype. Reusing each
candidate observation for both comparisons avoids six redundant builds versus
two separate seven-pair cohorts. All three producers compile the same frozen
`3fd30c00` input at the same active cache/output/TMPDIR paths, with independent
cache contents per role. Flags are generic ARM64/neon, balanced, full static
runtime/stdlib, one worker/shard. Three initial fresh-cache observations remain
separate from warm statistics. The complete cohort and source/tool/producer/
revision/status guards pass, on the same Apple M1 Max host.

| Round | Accepted prefix seconds | Unpromoted prototype seconds | Corrected candidate seconds |
| --- | ---: | ---: | ---: |
| 1 | 44.94 | 43.99 | 43.83 |
| 2 | 44.82 | 43.94 | 43.61 |
| 3 | 44.99 | 43.88 | 43.99 |
| 4 | 44.90 | 43.79 | 44.13 |
| 5 | 44.88 | 43.91 | 43.94 |
| 6 | 44.80 | 43.96 | 44.05 |
| 7 | 44.12 | 44.05 | 44.01 |

Against the accepted prefix compiler, the **median paired change is −2.0945%**,
with the existing seeded 10,000-resample paired-median interval
**[−2.4700%, −1.6741%]**. All seven rounds favour the corrected candidate.
Separate medians are 44.88/43.99 seconds; their ratio is not the paired estimator.
Median maximum RSS is **842,383,360 / 842,366,976 bytes**, only 16 KiB lower:
no meaningful RAM reduction is established.

Against the immediate unpromoted prototype, the median paired change is
**+0.0683%**, interval **[−0.3637%, +0.2507%]**: no clear throughput change.
Median RSS is 842,334,208 / 842,366,976 bytes, a 32 KiB difference. The concrete
improvement over that prototype is removal of its 208-byte forwarding frame,
not another claimed speed gain. Both comparisons use the same candidate
observations; they are correlated and must not be treated as independent
cohorts or multiplied into a cumulative saving.

Fresh dependency-cache observations, excluded from those statistics, are:

| Producer | Seconds | Maximum RSS bytes |
| --- | ---: | ---: |
| Accepted prefix | 58.39 | 891,273,216 |
| Unpromoted prototype | 56.01 | 891,191,296 |
| Corrected candidate | 56.20 | 891,224,064 |

These are not physical-cold-cache measurements. All **24 generated compilers**
are 8,922,416 bytes and have equal normalised content, SHA-256
`6cf38962b3c510f085eb3c3e31b2a04e84dfe5c26b14f9cf38fe55b8676d4588`.
Every generated compiler passes the frontend fixture. Raw runtime objects repeat
within each role and match across all three roles under the existing exact
wrapper-cache-key normalisation. Comparing fixed new-source output does not
replace the separate changed-library programme gates.

The 330-file compiler-cohort/frame payload is independently streamed and checked
by every payload size/hash, full extraction consumption and closing originals,
archive SHA-256
`e1732b0cd54a836983c399849b32e500252e44dd9613f19e5801151f97469083`.
Only then were four completed caches, three exactly matched producer copies and
three exactly matched generated-output copies removed. The
[duplicate catalogue](measurements.duplicates.tsv) identifies surviving canonical
images. Unique outputs, the frame programme, normal/unstripped predecessors,
raw observations and failed analyser records remain. Restore archived paths
before old manifests. The final usage observation is 2,853,912,576 bytes,
below 3 GB; retention is local.

Local evidence is `.bench-work/evidence/strings-index-direct-callers`. Resource
and final correctness gates pass as recorded below. For future amd64, use the same library-level conversion removal
and direct helper calls, while checking its own ABI, stack and runtime costs;
no amd64 performance result is established.

The [next native-read audit](native-read-follow-up.md) records existing owning
slot metadata and conservative exclusions; it is read-only and excluded from
all source and measurements in this phase.

## Thirteen programme controls

All thirteen existing workloads pass exact expected stdout and empty stderr on
the accepted baseline, corrected candidate and LLVM controls. Prepared inputs,
original sources, retained images and analysis tools are authenticated against
the unchanged reference archives before reuse. Closing source/producer/tool/
archive/revision/status checks pass.

Twelve corrected images match the accepted prefix code/data after the strict
normaliser excludes only UUID/signature metadata and the exact diagnostic
runtime-wrapper cache key. Its independent code/string/section/malformed/class
controls pass. Their verified LLVM images are reused. The syntax tool has changed
code and matches the immediate experimental predecessor compiling the new
library; fresh matching LLVM semantics also pass. No compiler generation change
is inferred merely from changed stdlib output.

For the sole changed workload, fifteen rotating samples of five executions per
role give median paired runtime change **+0.01153%**, interval
**[−0.67229%, +0.49188%]**: no clear runtime change. Separate medians are
0.095568 seconds accepted baseline, 0.095614 corrected candidate and 0.177750
LLVM. All 45 batches and closing image/tool/source checks pass. No additional
runtime cohort is needed for the twelve code/data-identical workloads.

Every direct programme file size is unchanged. Twelve section sums are also
unchanged. The syntax tool's separate dimensions are:

| Measure | Accepted prefix | Corrected candidate | Fresh matching LLVM |
| --- | ---: | ---: | ---: |
| File bytes | 371,424 | 371,424 | 1,025,440 |
| Summed section bytes | 321,861 | 321,893 | 981,903 |
| Standalone maximum RSS bytes | 1,736,704 | 1,753,088 | 2,244,608 |

The 32-byte section increase is reported independently of file alignment and
RSS. Section sums include zero-filled sections and exclude segment padding and
link-edit metadata. Standalone RSS values are individual observations, not heap
sizes or a demonstrated RAM regression/reduction. The
[full size table](programme-sizes.tsv) preserves each workload separately.

The programme/control/runtime/size archive is independently streamed and checked
against every payload size/hash and closing original, SHA-256
`6f01e55b8cd2e647151a48d843baf8397866e48841b2a77b6229f938d6b9e07f`.
Only then are the completed dependency cache, 84 derived normalisation working
files and exactly matched image copies removed. The accompanying duplicate
catalogue identifies survivors; raw images, controls, expected outputs and
measurements remain. Restore archived paths for older manifests. Retention is
local; final compiler memory/correctness gates also pass below.

## Final resource and correctness gates

Separate calibrated native-observer runs confirm effectively unchanged compiler
memory. Fresh kernel root RSS is 891,289,600 / 891,240,448 bytes; warm kernel root
RSS is 842,399,744 / 842,366,976 bytes (accepted prefix / corrected candidate).
Warm root footprint is 834,929,576 / 834,913,216 bytes. Native wait4 peaks agree
with kernel root RSS. Observer self-controls cover a freed allocation pulse,
child exclusion, exit status, mapped-region teardown and malformed commands.
These differences do not establish a RAM saving; heap bytes and allocation
volume remain unavailable.

Periodic fresh process-tree peaks are separately 1,009,369,088 / 984,662,016
bytes. Periodic sampling can miss spikes and counts shared pages repeatedly;
it is not interchangeable with root kernel peaks. Profile output file sizes
are both 8,922,416 bytes, summed sections both 8,694,270 bytes, with equal
normalised content and passing frontend checks.

Separate phase traces show direct emission 22,434 / 21,683 ms, reachability
5,012 / 4,922 ms and assembler 6,411 / 6,434 ms. Whole trace spans are
55,256 / 54,018 ms. Nested phase groups overlap; these diagnostic runs are not
an additional throughput cohort or independent evidence of phase speedups.

Existing allocation and frame/stack-forwarding tests pass on both backends.
Coroutine stack migration passes debug/none/aggressive policies on both
backends, including calls, stack depth and worker variations. Gzip passes
14,504 guarded cases in each native, LLVM and native-coroutine configuration.
Cancellation/waiter and scoped-owner cancellation checks pass on both backends
with one/four workers and arena size 1,280. Exact outputs and empty stderr are
checked. No permanent test or controller is added.

The 282-file profiling/correctness/frame payload is independently extracted and
verified by each size/hash, full stream consumption and closing originals:
SHA-256 `b4a06b5ad450d3f5766ce48d72552885a275199a34557d4f58c48efb4faa3bd3`.
Only completed caches and exact duplicate output images were then retired.
Unique producers and raw evidence remain locally; restore archived paths for
older manifests. This is local retention, not an off-host backup.

## Main promotion

The exact validated source is rebuilt from main with generic ARM64/neon,
balanced policy, full static libraries and one worker/shard. The fresh
unstripped compiler is **9,685,136 bytes**, SHA-256
`da12089e87ac4c56c740a5e88d1a4a282257a93103c0ed4743d58cc9c881a1cd`.
Its frontend fixture and existing strings suite pass (135 checks on each
backend), followed by closing source, producer, driver, revision and worktree
checks. The root and installed compilers are untouched. This unstripped size
is separate from the 8,905,056-byte normal candidate above.

Acceptance is based on the 2.09% paired compiler-time improvement, effectively
unchanged memory, eliminated forwarding frame, unchanged programme file sizes
and no demonstrated runtime regression. The syntax tool's 32-byte section
increase remains recorded rather than hidden by file alignment. Follow-up
native list-read work remains a separate experiment.

The completed main-promotion payload is archived separately, SHA-256
`8b7bc92e07408888e988c1368251cd3f76ac047c1dcf919d135f65bc409afd84`.
Every extracted payload size/hash, full stream consumption and closing original
passes before the completed promotion cache is retired. The unique unstripped
main producer, normal candidate and predecessors remain. Restore the cache for
older manifests. Acceptance is committed on main as `faac7da5`.
