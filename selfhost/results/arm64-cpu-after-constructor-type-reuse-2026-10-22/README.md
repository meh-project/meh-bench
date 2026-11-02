# CPU and memory targets after constructor query reuse

Fresh calibrated profile of accepted main `af454c62` (compiler source promoted in
`a93c8f04`). Normal-policy symbol-preserving producer: runtime `auto`, `-O2`
(balanced), generic ARM64/neon, static libraries, one worker/shard. SHA-256
`02df24dfbfb8332b7276bdb482385c7f23d522bb6a763b4eb029fc6ef8a6c251`,
9,633,952 bytes. The **workload** builds the same full-runtime static compiler
cohort used by paired timing; producer and workload runtime policies are distinct.
Root/installed compilers are untouched. All runs are serial.

Time Profiler 27.1 (27A9275), Apple M1 Max/Mac Studio, 32 GB RAM. Root PID 8953,
lifetime 38.690592 seconds. Denominator: **28,426 Running samples / 28.426 seconds
CPU weight**, including 35 ms of unavailable backtraces (0.123%). External
assembler/linker child CPU is excluded. Inclusive percentages overlap; they are
not additive or predicted savings. Differences from previous profiles do not
replace the accepted seven-pair 1.96% throughput result.

| Inclusive root CPU cost | Percentage |
| --- | ---: |
| Analysis | 17.23% |
| Expression typing | 14.71% |
| String-copy helper | 9.01% |
| Lexing | 8.69% |
| Decoded local allocation | 8.52% |
| Stack-value forwarding | 8.34% |
| String joining | 6.23% |
| Epilogue replacement in the backend | 5.77% |
| Function instruction lookup/decoding | 4.11% |
| Class descriptor lookup | 4.09% |
| Declared-type lookup | 3.78% |
| Register-identity conversion | 0.95% |

See [inclusive](top-inclusive.tsv), [self](top-self.tsv), [callers](callers.tsv)
and [coverage](coverage.tsv). Self costs include byte copying 7.22%, release
6.38%, concatenation 5.80%, allocation 5.33% and map iteration 4.74%.
Necessary ownership operations are not redundant merely because they are hot.

## Strongest bounded leads

The copy helper accounts for 4.56% of root CPU under `Join` and 4.43% under
`Replace`. Independent disassembly of the accepted producer shows a 108-instruction
helper with a 65-instruction byte loop. **Each iteration retains the destination
list and releases it after the store.** Two parameter-cleanup releases occur
outside the loop and must remain. There are also two cold bounds-failure call
sites. See the [static summary](copy-helper-summary.tsv). This suggests extending
the existing owning-local lifetime proof to primitive indexed stores, subject to
alias/index/RHS/owner-replacement and policy fallbacks. It does not establish that
the temporary protection is removable in general. No library raw-copy bypass or
new runtime ABI is proposed.

All five backend `Replace` call sites are independently disassembled and matched
to sampled PCs. [Individual attribution](replace-sites-labelled.tsv):

| Replacement operation | Root CPU |
| --- | ---: |
| Convert epilogue to allocation marker | 2.56% |
| Restore allocated final epilogue | 0.76% |
| Remove epilogue for compaction analysis | 1.77% |
| Write compacted epilogue | 0.68% |
| Remove leaf frame restoration | 0.004% |

Avoiding construction followed by replacement is a separate instruction-processing
lead. Preserve opaque assembly, fallback frames, debug/unwind behaviour and output
before measuring it. Deeper graph colouring is a weaker lead: colouring itself
has one sampled millisecond (0.0035%), liveness 0.148%; the allocation headline
also includes decoding, scanning and string reconstruction.

## Memory observations

The separate accepted-candidate kernel observations remain roughly **890.7 MB
fresh / 841.8 MB warm root RSS**, with no meaningful change from the predecessor.
These are compiler process peaks, not process-tree or heap measurements. The
[resource report](../arm64-constructor-type-reuse-2026-10-22/README.md)
keeps physical footprint, loaded sections, helper frames and sampled child-tree
RSS separate.

Reusing authenticated phase/RSS records, with source target distinguished from
mehkfile evaluation, gives these candidate sampled maxima:

| Phase | Sampled root RSS |
| --- | ---: |
| Mehkfile evaluation | 79.6 MB |
| Compiler source loading | 451.5 MB |
| Compiler analysis | 470.9 MB |
| Reachability | 685.0 MB |
| Function emission | 748.4 MB |
| Assembly joining | 794.2 MB |

The [full phase table](phase-memory-by-target.tsv) conserves all samples and checks
root PID/RSS, timestamp alignment and phase pairing. It locates process growth,
not live-object ownership; the higher transient kernel peak is missed by periodic
sampling. Heap bytes/allocation volumes remain unavailable. Larger memory work
should investigate retained source/analysis structures and assembly intermediates
before assuming a register allocator change will help. The earlier
[release-pieces](../arm64-release-assembly-pieces-2026-10-21/README.md) and
[deferred-write](../writefile-deferred-copies-2026-10-21/README.md) experiments
already have limited gains/trade-offs; do not repeat them unchanged.

## Controls and retention

Reader, probe and controls are authenticated against the preceding normal-policy
archive. Only six caller-selection names are added; weight parsing is unchanged.
Fresh checksum/hot/caller/idle controls and ten reader controls pass. Warm/profile
images are byte-identical, SHA-256
`b5391ec475255a270a2860d51b10c95639ddcff89a5e87faaa72555fec66245a`.
Frontend and source/tool/producer/revision/status closing guards pass. Primary
reader: 19.96 seconds / 83,968,000-byte RSS, separate from compiler memory.

The existing call-site reader is authenticated unchanged. The current native
probe verifies ASLR normalisation and non-leaf return-PC-minus-one against actual
`bl` instructions. All sampled replacement PCs match static calls, weights sum to
the original caller edge, and aggregate coverage/inclusive/self tables remain
byte-identical. BSD time initially cannot read sandboxed `kern.clockrate` after
the reader finishes; preserve that output, then rerun only the reader with host
permission. Both result sets are byte-identical. The permitted reader uses
19.16 seconds / 84,623,360-byte RSS. No compiler or sampling run repeats.

Archives are independently streamed/extracted with per-file size/SHA, full
consumption and closing-original checks:

| Evidence | SHA-256 |
| --- | --- |
| CPU recording, raw XML, controls, inputs and analyses | `54cd8fb57b24fa475299a6ed7bf5a14b67cbb7ee09f6fdb317fbbcd0fc81161f` |
| Call sites, probe/disassembly and phase-memory refinement | `ac9b1b21c282e8385e4b3102c2643c78f6c2b293c1184059bec1e854ffee9dcb` |
| Static copy-loop inspection | `2fd3afd9c44e175bddb59914bfa12129a7eca036255dbfa2bbe85fccc8a930c5` |

The completed dependency cache and identical warm output are retired after
primary verification. Subsequently, native recordings and derived XML working
copies are independently re-extracted and checked per-file against the primary
archive before retirement to preserve the work-folder budget. Complete raw data
remain archived; analyses, controls and useful compiler remain directly available.
Restoration metadata is recorded with the
[indexed-store experiment](../arm64-local-list-stores-2026-10-22/README.md).
Restore retired paths before historical guards. Work stays below 3 GB, with
350 MB preflight reserve for profiling. Local retention only, not an off-host backup.

[Next bounded work](next-step.md) keeps all broader MIR/ARM64 categories active
and records the applicable future amd64 ideas. No new compiler optimisation is
implemented by this profiling checkpoint.
