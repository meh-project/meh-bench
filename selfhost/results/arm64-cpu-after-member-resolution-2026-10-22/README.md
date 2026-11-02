# CPU costs after member-call resolution

Policy clarification: this diagnostic producer uses runtime `full`; normal
self-host producers use `auto`. Its attribution describes the diagnostic variant.
The [next matched-policy profile](../arm64-cpu-after-register-identity-2026-10-22/README.md)
uses a symbol-preserving normal-policy producer. Do not interpret percentage
differences between these profiles as measured speedups. Paired throughput
comparisons used matched normal producers and remain valid.

Fresh calibrated profile of accepted main **`ea91f085`**, using its newly built
unstripped compiler `d69155ce38caa067ef22f268536a02a5fd79b0f2f433f260b8ddfc0e68d65494`
(9,635,904 bytes). Generic ARM64/neon, balanced/full-static libraries, one
worker/shard, warmed dependency cache and the same frozen main input/output path.
Root/installed compilers are untouched. No concurrent builds, tests or profiling.

Time Profiler 27.1 (27A9275), Apple M1 Max/Mac Studio with 32 GB RAM. Root PID
60680, profiled lifetime 40.713769 seconds. The denominator is **30,475 Running
samples / 30.475 seconds CPU weight**; 37 ms of unavailable backtraces remains in
the denominator (0.1214%). External assembler/linker child CPU is excluded.
Inclusive costs overlap and are not additive. Neither this run nor differences
from historical profiles replace paired compiler-throughput measurements.

| Inclusive root CPU cost | Percentage |
| --- | ---: |
| Expression type resolution | 17.23% |
| Stack-value forwarding | 9.46% |
| Decoded local allocation | 8.86% |
| Declared-type resolution | 6.17% |
| Function-field call resolution | 5.28% |
| Class descriptor resolution | 4.04% |
| Register-identity conversion | 3.47% |
| Local used-register collection | 2.17% |
| Resolved class-field scan | 2.06% |

Important direct caller edges are register-identity conversion under forwarding
1.3585%, under local used-register collection 1.3158% and under decoding 0.7974%.
Map iteration under declared-type resolution is 2.0968%, and under class lookup
1.5619%. These are overlapping attribution clues, not projected savings.

Self costs remain distributed: release 5.79%, byte copying 5.62%, map iteration
5.46%, concatenation 5.36%, string release 5.32%, raw allocation 5.05% and allocation
locking 3.71%. Necessary runtime ownership is not redundant merely because it is
hot. See [inclusive](top-inclusive.tsv), [self](top-self.tsv), [caller](callers.tsv)
and [coverage](coverage.tsv) tables for all individual observations.

## Profiler controls and retention

Reader, probe, controls and detailed caller reader are authenticated against the
preceding independent profile archive. Only driver paths and two new caller
selection names change; weight parsing is unchanged. Fresh probe checksum,
hot-function/caller ratios, idle/cold exclusions, consolidated reference/weight/
recursion/filtering control and nine malformed-input controls pass. One detailed
reader run replaces the previous extra analysis pass. Reader resource use is
22.30 seconds / 86,081,536-byte RSS, distinct from compiler memory.

Warm/profile compiler images are raw byte-identical, SHA-256
`ad52defcac26d7a2c4b2f61f0a401a36df1b44fd1a3b5c5b6539e9aec4016497`.
The generated compiler passes the frontend fixture. Original input/source,
producer/controller/tool and revision/worktree identities close.

A sampled work-folder observation during xctrace export reaches 3,016,716,288
bytes, violating the strict 3 GB budget despite a 180 MB preflight reserve.
Usage falls when profiler staging retires; this observation is not an absolute
peak measurement. To prevent recurrence, future profiling requires **350 MB**
reserve. Independently archive/extract/check 2,925 duplicate reports from the old
suffix checkout, verify canonical archive copies and closing originals, then
reversibly omit only those report directories using saved Git sparse patterns.
Its archive SHA is
`cf02132382e30acffa55dac65c8506e6f7f3d1d9552761d2ee0d1a4a772512bc`.
Main reports and useful unique compilers remain.

The new CPU archive contains 435 payload files plus two manifests, SHA-256
`ed87b5ebeeceb5616dc3472602de8361e2fe8cfafbe8f9bf9ef43840a8cd5692`.
Full independent extraction verifies each size/SHA, stream consumption and
closing originals before only the completed dependency cache and exact warm
output duplicate are retired. Native recordings, XML, analyses and controls
remain under `.bench-work/evidence/arm64-cpu-after-member-resolution`.
Restore retired paths before replaying old guards. Local retention only.
Work-folder usage after retention is 2,631,315,456 bytes.

## Next bounded experiment

Try avoiding parse/format round trips in `arm64MachineRegisterIdentity` for
canonical decimal register spellings. Return existing canonical x/v names where
valid, and build the existing canonical alias for w/d/s/q without integer parsing
or decimal formatting. Keep the complete predecessor parser as fallback for
noncanonical spellings, including signs, whitespace, octal/hex/binary forms and
invalid/range cases. Preserve x31 rejection, v31 acceptance and all alias-based
invalidation behaviour. Do not add mutable descriptor caches, widen objects or
change allocator limits.

Use a single batched actual-old/new identity oracle on native/LLVM, existing
allocation/frame tests, strict unchanged-output and three-generation gates before
compiler-cost measurements. Keep it isolated unless the measured benefit clearly
justifies time, memory, size and correctness costs. No generated-output cache
revision bump while output remains identical.

Declared-type/name scans remain another lead, but reordering built-in/exact/
suffix resolution could change shadowing and qualifier precedence. Do not use
that as a speculative fast path without proof. Future amd64 can avoid similar
canonical-name parsing where its subregister aliases and partial-write effects
are independently preserved; no amd64 performance claim follows from this run.

Later storage retention independently re-extracts and checks this archive's
compiler/probe XML exports, including size/SHA, full consumption and closing
originals, then retires those derived working copies. Native recordings, analysis
tables, controls and archives remain. Restore the named members before replaying
original reader/input guards; see the [per-file retention record](../arm64-register-identity-2026-10-22/profile-export-retention.tsv).
