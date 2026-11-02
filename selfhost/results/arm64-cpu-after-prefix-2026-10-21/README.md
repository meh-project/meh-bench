# Refresh CPU attribution after prefix comparison

The next bounded lead is `strings.copyStringBytes`: **9.13% inclusive root
CPU**, split between Join (4.65%) and Replace (4.47%). IndexOf accounts for
3.87%. These are profiling observations, not promised speed-ups. No compiler
or standard-library source changes accompany this checkpoint.

## Recording and controls

Recorded clean main `e40d215ca7e306a2389d14e68ba178d18954e344` with the
verified prefix-promotion unstripped producer, 9,684,752 bytes, SHA-256
`e4c3f0f2ce7364ff30ddf5c6db45d42d88da9c942f1e56274d9499e672caa7ad`.
One ordinary compiler build warmed the dependency cache before recording the
same input, cache and output paths using Time Profiler 27.1. Both builds use
generic ARM64/neon, balanced optimisation, full static runtime/stdlib and one
worker/shard. Builds and measurements ran serially.

The fresh calibration probe passes its independent recurrence checksum,
hot-chain/caller attribution and idle/cold exclusion checks. The consolidated
reader control and nine malformed-input controls pass. Reader/control/probe
sources were authenticated against the previous verified profile archive;
only selected caller names were extended. Parsing and weighting are unchanged.

The compiler exits zero after a 45.283-second profiled process lifetime.
Analysis selects root PID 71960 and Running samples: **35,788 samples / 35.788
seconds CPU weight**. Unavailable backtraces retain 28 ms (0.0782%) in the
denominator. External assembler/linker CPU is excluded. Inclusive percentages
overlap and must not be summed. Analysis costs 23.64 seconds and 88,883,200 bytes
maximum RSS; those are reader costs, not compiler memory measurements.

Warm and profiled output images are byte-identical, SHA-256
`5b5b7ada2012330b33036e89b60bb7c46f312e48b86e768cfd90076635051753`.
The generated compiler passes the existing frontend reachability fixture.
Closing source, producer, tool, revision and worktree guards pass.

## Attribution and next experiment

| Function | Inclusive root CPU |
| --- | ---: |
| `arm64ExprType` | 16.36% |
| `arm64ForwardFunctionStackValues` | 11.30% |
| `arm64AllocateDecodedLocalHomes` | 10.12% |
| `strings.copyStringBytes` | 9.13% |
| `strings.Join` | 6.45% |
| `strings.Replace` | 6.45% |
| `arm64DeclaredType` | 5.50% |
| `strings.IndexOf` | 3.87% |
| `strings.HasPrefix` | 0.60% |
| `arm64ClassFieldOffset` | 0.36% |
| `arm64CollectionParametersBorrowed` | 0.064% |

Byte copying is the stronger small experiment before additional search work.
A candidate can validate complete source/destination ranges once, then use
existing raw byte loads/stores while keeping both owning arguments alive.
Preserve forward-copy overlap behaviour, including differently headed views
of the same storage. Keep the original indexed fallback for invalid ranges,
zero/negative counts and associated failure behaviour. Arbitrary offsets make
wide loads inappropriate without a separate alignment-contract audit.

This needs old/new behavioural comparisons, binary-content tests for existing
Join/Replace/Repeat coverage, both backends and fresh self-host verification
before controlled predecessor measurements. No ownership weakening, runtime
ABI change or compiler optimisation is proposed. The source-library idea may
also benefit future amd64; no amd64 performance result is established.

The profile denominator and source revision differ from earlier profiles.
Percentage changes and instrumented process lifetimes are not cumulative
throughput gains. Ordinary paired builds remain the performance evidence.

## Retention

Local evidence is `.bench-work/evidence/arm64-cpu-after-prefix`. The complete
archive contains 427 payload files plus both manifests, SHA-256
`9b05a14cc8b93051f2def0ab5aeb9a103caba1e8b2a284abd423ac6660d37db2`.
Independent streamed extraction verifies every payload size/hash, complete
stream consumption and closing original identities. Only the completed
dependency cache and byte-identical warm-output copy were removed afterwards.
Raw recordings, XML, controls, analysis and useful compiler images remain.
Restore archived paths before rerunning original manifests. This is local
retention, not an off-host backup. The work folder is 2,940,776,448 bytes,
below the agreed 3 GB limit.

To make recording room, the older cache-key canonical assembly was separately
extracted and hash-verified against its unchanged archive and original before
removal. Its exact archive member is recorded in the accompanying retention
table; restore it before rerunning the older assembler-input manifests.

Later storage retention independently re-extracts and checks this archive's
compiler/probe XML exports, including size/SHA, full consumption and closing
originals, then retires those derived working copies. Native recordings, analysis
tables, controls and archives remain. Restore the named members before replaying
original reader/input guards; see the [per-file retention record](../arm64-register-identity-2026-10-22/profile-export-retention.tsv).
