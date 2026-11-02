# Refresh CPU attribution after owning-local reads

The next bounded lead is function-valued member resolution. It accounts for
**7.60% inclusive root CPU**, and source inspection finds a duplicate class
lookup plus speculative getter-node construction on ordinary member calls.
No compiler change or new performance claim accompanies this profile.

## Recording and calibration

Recorded clean main `774e86c2` using the freshly verified accepted unstripped
compiler, 9,635,808 bytes, SHA-256
`c92921a24b8225a7137fb68ad02f50492016dd285f3f204a104efafa791b1764`.
An ordinary compiler build warms the dependency cache before recording identical
input/cache/output paths with Time Profiler 27.1 (27A9275). Flags are generic
ARM64/neon, balanced, full static runtime/stdlib, one worker/shard. All builds,
benchmarks and profiling are serial. This updates the denominator after both
shared search and owning-local reads; earlier percentages are not cumulative.

The fresh probe passes its independent recurrence checksum, hot-chain/caller
attribution and idle/cold exclusion. The consolidated reader control and nine
malformed-input cases pass. Probe/reader/controls match the preceding verified
archive; only selected caller names are extended. Parsing and weighting remain
unchanged.

Root PID 42080 exits zero after a 42.797810-second instrumented lifetime.
Analysis selects **32,713 Running samples / 32.713 seconds CPU weight**. Missing
backtraces retain 30 ms (0.0917%) in the denominator. External assembler/linker
CPU is excluded. Inclusive costs overlap and must not be summed. Ordinary paired
builds remain the throughput evidence; this is a diagnostic observation.

Warm/profile output images are byte-identical, SHA-256
`ce4c40edfc4667467b53f5b7e0a4ba4f2fc74f9540c6f3b1ad5f87b0d99d7d2c`.
The generated compiler passes the existing frontend fixture. Closing source,
producer, reader/controller, revision and status identities pass. Primary analysis
costs 23.79 seconds / 87,441,408 bytes maximum RSS; these are reader costs,
not compiler RAM.

## Remaining costs

| Function | Inclusive root CPU |
| --- | ---: |
| arm64ExprType | 18.05% |
| arm64ForwardFunctionStackValues | 9.34% |
| arm64AllocateDecodedLocalHomes | 8.73% |
| arm64FunctionFieldCallWithType | 7.60% |
| strings.copyStringBytes | 7.55% |
| arm64DeclaredType | 6.16% |
| arm64ClassInfo | 5.84% |
| arm64ClassField | 4.59% |
| strings.IndexOf wrapper | 2.19% |
| arm64ClassFieldOffset | 0.49% |
| arm64BorrowLocalListRead | 0.0031% |

The recursive index predicate has no named sample; absence is not zero cost.
Generic escaped search symbols remain distinct raw identities in the archived
tables. No alias names are merged. Root self costs include map iteration (5.78%),
raw allocation (5.15%) and raw free (3.46%), but those aggregate callers differ.

Extended attribution reuses this same recording. Coverage, inclusive and self
tables are byte-identical to the primary analysis. The first detailed reader
completes but its time wrapper cannot read sandboxed kern.clockrate; that partial
resource record and analysis remain. Re-running only analysis with host access
produces identical caller rows and complete resource metadata (24.02 seconds,
88,064,000 bytes maximum RSS). No compiler/probe recording is repeated.

| Caller edge | Root CPU |
| --- | ---: |
| ClassInfo → map iteration | 2.28% |
| DeclaredType → map iteration | 1.89% |
| FunctionFieldCallWithType → ClassField | 3.93% |
| FunctionFieldCallWithType → ClassInfo directly | 2.02% |
| ForwardFunctionStackValues → register identity | 1.31% |
| LocalUsedRegisters → register identity | 1.23% |

## Next bounded experiment

`arm64FunctionFieldCallWithType` constructs a getter before asking
`arm64GlobalKey` whether the member denotes a global function value. Ordinary
method calls therefore construct and discard a Node. Its unchanged public
constructor allocates five empty Node lists and one empty comment list.

Share the member-global-key predicate without constructing a Node. Construct the
normal getter only after a global/class function-valued field is confirmed,
preserving its source/line, receiver-list alias, global precedence and local
module-name shadowing. Reuse the already resolved StructInfo for its field scan;
the existing ClassField helper immediately performs the same pure lookup again.
Keep fresh lookups on later queries: no descriptor/type-result cache is proposed.
Do not alter public Node defaults, constructor signatures, layouts or runtime ABI.

First validate the predicate with actual old/new batched cases and existing
function-value/global/field/closure semantic tests. Require unchanged generated
assembly/output before timing. Retain debug/sanitiser/size policies, allocator
limits, conservative fallbacks and fresh three-generation static verification.
Compare with the accepted owning-local predecessor; preserve all workload and
resource dimensions separately. Keep the experiment isolated until benefits
justify it. This compiler-level allocation/query reuse is also an amd64 lead,
requiring its own backend evidence; no amd64 result is measured.

## Retention

The 434-file profile payload plus two manifests is independently streamed and
checked by every extracted size/hash, full consumption and closing originals,
archive SHA-256 `1a4ac1956b8711924f6612efa8124e1e02fab20b157efe3797a7214db93dd2ba`.
Only the completed dependency cache and byte-identical warm-output copy are then
retired. Recordings, XML, controls, both detailed analyses, useful compiler output
and the original archive remain locally. Restore retired paths before historical
manifests. Retention is local, not an off-host backup. Work-folder usage is
2,776,580,096 bytes, below 3 GB.

Later storage retention independently re-extracts and checks this archive's
compiler/probe XML exports, including size/SHA, full consumption and closing
originals, then retires those derived working copies. Native recordings, analysis
tables, controls and archives remain. Restore the named members before replaying
original reader/input guards; see the [per-file retention record](../arm64-register-identity-2026-10-22/profile-export-retention.tsv).
