# Share bytewise search without string conversions

**Keep revision `c40bf5f7` experimental.** Final frame inspection finds an extra
208-byte wrapper frame on byte-list search paths. The compile-time improvement
and programme controls below hold, but this avoidable stack cost needs a bounded
revision before promotion. The follow-up will call the shared helper directly
from internal byte-list callers; no public API change is needed.

Isolated source `c40bf5f7` makes IndexOf search immutable string bytes directly.
One private generic `indexOfSequence[T]` owns the unchanged short-needle and
Boyer–Moore–Horspool algorithm; IndexOf supplies strings and the existing
`indexOfBytes` wrapper supplies byte lists. Existing splitting/replacement callers
keep their entry point and `from` behaviour. This removes two `strbytes`
conversions from IndexOf without duplicating the search algorithm, using raw
memory operations or changing runtime ABI. Backend cache revision v20 remains;
the standard-library source fingerprint covers this implementation change.

The [fresh profile](../arm64-cpu-after-prefix-2026-10-21/README.md) attributes
3.87% inclusive compiler CPU to IndexOf. Seven ordinary pairs now show **1.73%
less compiler build time**, with effectively unchanged maximum RSS; see the
complete cohort below. The [raw byte-copy candidate](../strings-byte-copy-2026-10-21/README.md)
is excluded. Source implementation changes are not promoted on main at this
checkpoint. Separate compiler profiling and affected correctness gates remain
required; the completed programme controls are recorded below.

## Focused correctness and script compatibility

The complete existing strings family passes direct ARM64 and LLVM, **135 checks
each**. No permanent fixture, assertion or controller is added. One temporary
augmented fixture uses the actual previous IndexOf/byte-list bodies extracted
from `30f48803`, rather than reimplementing an expected search algorithm. Two
backend builds cover:

- All **65,536 single-byte pairs**, including NUL and high bytes.
- **1,444 string cases** across 19 hay/needle lengths, start/end/interior matches
  and mismatches, including the 3/4-byte short/Horspool boundary.
- **8,664 byte-list cases** using the exact candidate generic body and indexed
  predecessor, with negative, zero, positive, end and beyond-end `from` offsets.
- Default-empty/nil input behaviour and repeated-byte Horspool shifts.

Lengths are 0, 1, 2, 3, 4, 7, 8, 9, 15, 16, 17, 31, 32, 33, 63, 64, 65, 127
and 256. Failures identify lengths, mode and offset. The ten oracle summary
assertions pass per backend. Source, producer, fixture, driver, helper, revision
and worktree guards pass. There is no build per case.

A separate trusted script exercises unbridged Count, reaching the generic
byte-list search through interpreted source, plus the existing IndexOf native
host bridge. Exact stdout is `string search script ok`, with empty stderr.
The compiler project's ordinary read-only mehkfile plan also resolves with the
candidate library. These checks use the existing production producer, SHA-256
`e4c3f0f2ce7364ff30ddf5c6db45d42d88da9c942f1e56274d9499e672caa7ad`;
closing input identities pass. No script exemption or native bridge is added.

The focused archive contains **38 payload files**, independently extracted by
stream with per-file size/hash, complete stream consumption and closing original
checks. SHA-256
`addb9bd0a69295baced58420992743c313c536725fffe400241e47adb0d0305e`.
Only completed focused dependency caches were removed afterwards. Active
self-host evidence is excluded. Local evidence is
`.bench-work/evidence/strings-index-no-copy`; restore archived caches before
rerunning their original manifests. This is local retention, not off-host backup.

For future amd64, source-level conversion removal and sharing the algorithm
across immutable strings/byte lists may avoid allocation before backend
optimisation. Generic specialisation can add compile cost and code size, covered
by the whole-compiler measurements below. No amd64 benefit or meaningful RAM
saving is established here.

## Self-host checkpoint

Three fresh static self-host generations pass using generic ARM64/neon,
optimisation level 2, one worker/shard and the same active cache pathname with
fresh contents each generation. First/second and second/third normalised content
comparisons pass, as does the frontend reachability fixture. Closing source,
producer, driver and revision guards pass. Diagnostic stage walls of 56/55/55
seconds are excluded from throughput claims.

The normal candidate is **8,905,136 bytes**, up **192 bytes** from the matching
normal prefix predecessor. Candidate SHA-256
`ca65ced69ddacef0249460fd0d866f27ecc11400471f2eb8e564c63e8b7ccb37`.
All three stage images and useful unstripped predecessors remain available.
The 17-file self-host payload is independently archived, extracted and fully
hash-verified, SHA-256
`6ea6c9dd50e23feb80f1ce70d3b8fc00823b62a78426fe10c7cc87d09e3045e3`.
Stage dependency caches were separately archived and independently verified
before removal; hashes are recorded with the local evidence. Verification use
stays below 3 GB (largest recorded observation 2,771,012 KiB). Restore caches
before original input manifests. Ordinary timing and RSS measurements follow
below; this is not a source promotion.

## Seven ordinary whole-compiler pairs

Seven alternating warm pairs compare the matching normal prefix predecessor
(`87c3b696…`) with this candidate (`ca65ced6…`). Both compile the same frozen
`c40bf5f7` compiler/stdlib input on an Apple M1 Max, generic default CPU/neon,
balanced optimisation, full static runtime/stdlib, one worker/shard. Both use
the same absolute active cache and output paths, with separate retained cache
contents per role. No profiling, concurrent compilation or benchmark runs.
Paths and input revision differ from older cohorts; these percentages must not
be multiplied into a cumulative speed-up.

| Pair | Prefix predecessor seconds | Shared-search candidate seconds | Paired change |
| --- | ---: | ---: | ---: |
| 1 | 43.30 | 42.55 | −1.732% |
| 2 | 43.28 | 42.55 | −1.687% |
| 3 | 43.01 | 42.52 | −1.139% |
| 4 | 43.36 | 42.43 | −2.145% |
| 5 | 43.40 | 42.65 | −1.728% |
| 6 | 43.49 | 42.48 | −2.322% |
| 7 | 43.46 | 42.61 | −1.956% |

The **median paired change is −1.7321%**, with the existing seeded 10,000-resample
paired-median bootstrap interval **[−2.1448%, −1.6867%]**. All seven pairs favour
the candidate. Separate wall medians are 43.36/42.55 seconds; their ratio is not
the paired estimator. Median user time is 39.62/38.84 seconds. Median maximum
RSS is **842,268,672 / 842,219,520 bytes**, only 48 KiB lower: no meaningful RAM
saving is claimed. These observations do not measure heap allocation bytes.

Separate fresh dependency-cache observations are 55.87/54.68 seconds and
891,273,216/891,174,912 bytes maximum RSS, excluded from warm statistics. They
are not physical-cold-cache measurements. The first sandboxed launch stopped
at host CPU identification before any build/sample; its records are preserved.
The actual cohort runs with the required host resource/identification access.

All **16 outputs** are 8,922,432 bytes and share normalised content SHA-256
`87da4e8f9cf03bcfc30716a4528f18b5a678dc8d7b982ccdff4c780366a3a178`.
The generated compiler passes the frontend fixture after each build. Runtime
objects repeat raw within each producer, and match across producers under the
existing exact wrapper-cache-key normalisation. Source, tool, producer, revision
and worktree closing guards pass. This demonstrates equal code generation for
the fixed new source input; it does not prove unchanged application performance
when their linked standard-library implementation changes.

The **222-file measurement payload** is independently streamed from its archive,
checked by per-file size/hash and full consumption, then checked against closing
originals. SHA-256
`89b0b2b181b837ad9334697e6c09c4e0d249c5deeca81114282a4343535d9870`.
Only then were completed dependency caches and four exact producer copies
removed. The accompanying duplicate catalogue identifies surviving canonical
producers; output images, measurements and failed setup records remain. Restore
archived paths before older manifests. Work-folder usage afterwards is
2,863,509,504 bytes, below 3 GB. All retention remains local.

The compile-time result is resolved in this cohort. Programme runtime/size and
loaded-section checks follow below; frame and separate profiling controls remain
before promotion.
The next separate compiler-local possibility is recorded in the
[primitive-read audit](native-index-read-audit.md). It is a proposal only and is
excluded from this candidate and all reported measurements.

## Programme semantics, runtime and size checkpoint

All thirteen existing workloads pass baseline, candidate and LLVM semantic
checks, with exact expected stdout and empty stderr. Prepared fixtures, expected
outputs, original sources and surviving comparison images are authenticated
against the unchanged suffix/prefix archives before reuse and rechecked after
execution. The candidate stdlib differs from its immediate predecessor only in
`strings/search.meh`; source, producer, tools, archives, revision and worktree
closing guards pass.

Twelve workloads match the prefix predecessor's code/data under the existing
strict executable normaliser: only UUID/signature metadata and the complete,
exact runtime wrapper filename cache key in `__TEXT,__cstring` are excluded.
The independent string/section/code/malformed/class controls pass. Their
authenticated matching LLVM images are reused, avoiding twelve redundant LLVM
builds. No runtime gain is inferred for these unchanged programmes.

The syntax tool has changed code. It matches the immediate predecessor compiling
the new library, independently of the producer change, and passes freshly built
LLVM semantics. **Fifteen rotating samples of five executions per role** show
median paired runtime change **−0.27895%**, bootstrap interval
**[−0.45990%, +0.17455%]**: no clear runtime change. Separate median seconds per
execution are 0.093385 predecessor, 0.093286 candidate and 0.173294 LLVM. All
45 runtime batches and closing input/image/source checks pass. This cohort is
separate from compiler build timings; no compile-time sample includes profiling
or programme measurements.

Every direct programme's file size is unchanged. The
[complete size table](programme-sizes.tsv) reports files and separately summed
Mach-O sections for all thirteen workloads and all three roles. Twelve direct
section totals are unchanged; the syntax tool is:

| Measure | Prefix predecessor | Shared-search candidate | Fresh matching LLVM |
| --- | ---: | ---: | ---: |
| Executable bytes | 371,424 | 371,424 | 1,025,440 |
| Summed section bytes | 321,861 | 321,853 | 981,903 |
| Standalone maximum RSS bytes | 1,736,704 | 1,736,704 | 2,244,608 |

The direct eight-byte section reduction is in `__const`; `__text` remains
293,432 bytes in both. Section totals include zero-filled storage and exclude
segment padding/link-edit metadata. RSS figures are separate single observations,
not heap sizes or a statistically established programme RAM saving. The first
size-analysis attempt used a method unavailable in system Ruby 2.6; the corrected
parser checks each total against its individual sections without repeating any
runtime benchmark. Normal-policy images are stripped, so stack frames still
require the separate symbol-preserving profiling build; no zero-frame conclusion
is drawn from absent symbols.

The 715-file programme/control/runtime/size archive is independently streamed and fully
verified against each payload size/hash and closing original, SHA-256
`f999b6d4f9983b4c3a723ea6da686e02f94248919b39ba0e24b08c2dc3b16106`.
Only then were the completed dependency cache, 84 derived normalisation working
files and exactly matched image copies removed. The
[duplicate catalogue](programmes.duplicates.tsv) identifies surviving originals.
Unique raw programme images, normal/unstripped compiler producers, control
sources and measurements remain. Restore archived paths before original
manifests. Work-folder usage is 2,874,978,304 bytes, below 3 GB. Retention is local.

The programme result resolves the workload runtime/size comparison without
claiming a new runtime gain or an overall memory reduction. Completed profiling
and correctness gates below expose the remaining wrapper-frame cost.

## Separate profiling and correctness gates

The authenticated native observer again passes independent self-task peak
checks, a freed 64 MiB pulse, exclusion of a 128 MiB child allocation, status 23,
twenty mapped-region teardown cases and malformed/missing-command rejection.
The periodic process observer's subtree/component controls pass. All four
compiler observations pass count/coverage, monotonic kernel peak/footprint,
exit-status and native wait4/root-peak agreement checks:

| Dependency cache | Root peak RSS: predecessor / candidate | Root peak physical footprint: predecessor / candidate |
| --- | ---: | ---: |
| Fresh | 891,256,832 / 891,158,528 bytes | 883,377,136 / 883,360,728 bytes |
| Warm | 842,285,056 / 842,219,520 bytes | 834,814,888 / 834,798,504 bytes |

These are separate diagnostic observations, not additional ordinary timing
samples or a meaningful memory reduction. Fresh-run periodic process-tree
maxima are 993,148,928 / 988,086,272 bytes; sampled root maxima are
874,397,696 / 876,412,928 bytes. Sampling misses spikes and tree sums can count
shared pages more than once. These values remain separate from kernel root
peaks, programme RSS, file size and section totals. Heap allocation bytes and
allocation volume remain unavailable.

Both diagnostic outputs match normalised content and frontend semantics, with
file size 8,922,432 bytes and summed sections 8,693,879 bytes for the same frozen
new-source input. Closing tools/source/producer/revision/worktree guards pass.
Selected phase observations from the fresh runs are:

| Phase | Predecessor ms | Candidate ms |
| --- | ---: | ---: |
| Target dependency/source preparation, exclusive | 2,471 | 2,466 |
| Target analysis, inclusive | 4,453 | 4,443 |
| Target reachability | 5,049 | 4,977 |
| Target validation | 1,032 | 1,019 |
| Target direct emission | 22,593 | 21,777 |
| Target assembler | 6,381 | 6,382 |
| Runtime-static IR, inclusive | 6,293 | 6,010 |

Phase spans are 55,674/54,438 ms, with 8,684/8,659 ms unattributed remainder
and no paired failed phases. Inclusive/path-group figures can overlap and are
not additive. Observer overhead and fresh runtime preparation exclude these
runs from throughput estimates. Direct emission and external assembly remain
large costs for the next bounded investigation.

Existing direct/LLVM allocation and machine/frame units pass. Both backends pass
the existing debug/none/aggressive stack-migration family. Gzip native, LLVM and
coroutine controls each pass 14,504 guarded output/history cases. Both existing
cancellation fixtures pass on each backend with one/four workers and a
1,280-byte arena; all eight recorded stdout/stderr pairs are independently
checked afterwards. No permanent test or controller is added.

## Symbol-preserving frame inspection and disposition

A fresh unstripped candidate compiler from exact frozen source passes the
frontend and closing source/tool/producer/revision/status guards. Its file is
9,685,184 bytes, SHA-256
`70e19c3d21b90ecefc8c8c458a89d7b3e52134b93d37efa9cda8015b77f90650`.
The retained unstripped prefix predecessor is authenticated independently.
Neither root nor installed compilers are replaced. Fixed entry allocations are:

| Function | Predecessor frame bytes | Candidate frame bytes |
| --- | ---: | ---: |
| Public IndexOf wrapper | 192 | 192 |
| Byte-list search algorithm | 368 | 368 |
| Additional byte-list forwarding wrapper | — | 208 |
| String search algorithm | Uses byte-list algorithm | 304 |

The byte-list algorithm retains 1,900 instruction bytes; its extra wrapper adds
164 instruction bytes and another frame to that call path. The string algorithm
uses 1,756 instruction bytes. These are per-function fixed frames and disassembly
counts, not whole-programme peak stack measurements. All selected functions use
one checked immediate entry subtraction; hidden secondary/dynamic stack
subtractions are rejected. Escaped generic names are decoded only for display.

The retained unstripped images have section sums 8,687,765 / 8,693,878 bytes and
`__text` 8,191,416 / 8,193,976 bytes. Their source/cache pathnames differ, so
these are actual artifact sizes rather than a controlled attribution of every
byte to the algorithm. Normal-policy file growth is only 192 bytes, and file
alignment can conceal section growth; file size alone is insufficient evidence.

The extra byte-list frame is a concrete cost despite flat programme timings and
RSS. Keep this revision unpromoted. The language specification makes lowercase
functions module-private; repository search finds only internal strings-module
calls to indexOfBytes. A small follow-up can remove that forwarding layer and
have those callers use indexOfSequence directly, preserving the shared algorithm
and public signatures. Reuse the consolidated oracle and existing gates.

The 302-file profiling/correctness/symbol/frame payload is independently streamed
and fully verified, SHA-256
`a4680e83e62c85b990ab2069c5c5d7165aaf078fe36a7857df65b0e077b8a289`.
Five completed caches and two exact profile-output copies are removed only after
all per-file size/hash, full extraction and closing original checks. Useful
unique normal/unstripped producers, one canonical profile output and raw records
remain; restore archived paths before original manifests. Local retention only.

Before these runs, another older checkout's 2,956 ordinary report copies were
independently archived/extracted and checked against originals, archive SHA-256
`13d8f864213e094e875700114e6315f721ce8cad3f3f0cb5b56087708813ae1a`.
Its compressed report-archive copies were separately matched to surviving main
archives with complete tar reads and closing hashes, before reversible sparse
checkout excluded duplicate reports. Main reports, canonical archives, compiler
images and source stay intact. The archive/retention records are included in this
phase payload; restore those old checkout paths with Git when needed. Work-folder
usage after final retention is 2,755,731,456 bytes, below 3 GB.
