# Complete compiler builds with preserved builders

Seven alternating warm pairs, collected across 17–18 October 2026 on Apple
M1 Max / Darwin 25.6 arm64 with LLVM 23.1.3. Both preserved compiler binaries
build the same current compiler source tree with balanced NEON, full static
runtime and static standard library settings:

```sh
bench/selfhost/compare-builders.sh BASELINE CANDIDATE NEW_DIRECTORY 7
```

Baseline is the preserved C-argument-load compiler from `d235d2bd`. Candidate
is the third verified native generation of the retained `a35948b8` sources,
including dependency-sensitive reachability. The measured input has those same
current sources; the recorded repository revision is `2943e0dc`, whose later
changes are evidence and tests. Both builders report `v0.73.2-dirty`.
[`builders.sha256`](builders.sha256) and [`sources.sha256`](sources.sha256)
identify the executables and input corpus exactly. The user's installation,
versions, tags and frozen bootstrap sources were unchanged.

## Warm complete builds

Each command forces recompilation of the compiler target, including assembly
and linking, while retaining its builder's prepared dependency cache. Column
medians are independent; no sample was omitted.

| Builder | Wall median (s) | Wall range (s) | User CPU (s) | System CPU (s) | Peak RSS (MiB) | Executable (bytes) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline | 166.88 | 166.66–174.36 | 162.42 | 4.54 | 872.34 | 11,599,152 |
| Candidate | 103.92 | 103.70–107.20 | 99.65 | 4.38 | 872.70 | 11,599,152 |

The candidate saves **62.96 seconds per build**, a **37.7% wall-time reduction**
or **1.61× throughput**. Every paired wall time improves. Peak RSS is effectively
unchanged: +0.36 MiB, about 0.04%. Generated compiler content and size match.

These preserved builders have different codegen generation histories, so the
comparison measures their aggregate execution speed. The earlier
[phase diagnostics](../reachability-2026-10-17/README.md) locate a substantial
saving in reachability scans; the present ordinary timing runs have phase
instrumentation disabled. Seven pairs on smaller tool object builds were
effectively flat in that earlier record.

The [output-pipeline study](../codegen-2026-10-17/README.md) separately records
seven warm stack/NEON/LLVM medians of 149.23 / 169.35 / 306.75 s, using one fixed
builder and its older fixed input sources. Its LLVM figure remains a historical
comparison; these new measurements cover before/after native builder execution.

## Preparation, validation and provenance

Each builder first performed one cold preparation, excluded from warm medians:

| Builder | Wall (s) | User CPU (s) | System CPU (s) | Peak RSS (bytes) |
| --- | ---: | ---: | ---: | ---: |
| Baseline | 177.63 | 173.05 | 4.64 | 961,495,040 |
| Candidate | 114.97 | 110.46 | 4.55 | 961,904,640 |

Each builder retains its own dependency keys. Cache directories are activated
at one fixed physical path outside the timed command, preserving identical
runtime diagnostic source paths and avoiding mutual cache invalidation.
Every warm build log confirms runtime archive reuse. No other compiler builds,
performance runs or profiling overlapped this collection.

All sixteen outputs passed the reachability fixture's compiler check and
matched the first output under the existing Mach-O UUID/signature normaliser.
Every member's complete runtime object bytes matched, in order, across all
sixteen observations. The archive member names contain temporary build
timestamps and are recorded separately. Final compiler and source identities
matched their initial manifests.

[`samples.tsv`](samples.tsv), [`medians.tsv`](medians.tsv),
[`normalised-hashes.tsv`](normalised-hashes.tsv), raw resource/build/validation
logs, runtime member hashes and [`runner.sh`](runner.sh) retain the collection.
BSD `time -l` peak RSS is resource-accounting maximum RSS, rather than summed
simultaneous process memory. Compiler checks and hash verification are outside
the measured commands.

The initial collection stopped after its two successful preparations because
the first archive guard compared raw archive bytes, including timestamped
member names. Compiler content already matched. Those original logs and
resources remain under [`initial-archive-guard/`](initial-archive-guard/).
After changing the guard to compare every object's bytes, the complete
collection restarted in a fresh directory. No measured warm sample was lost.

The reusable runner also accepts Apple's archive reader, which lists an index
member that LLVM's reader omits. A separate check of the actual hashing helper
confirmed that both readers produce identical hashes for all ten runtime
objects after excluding archive-index metadata. Invalid sample counts and Bash
syntax checks passed; evidence is under [`runner-validation/`](runner-validation/).

The current compiler also passed native three-generation fixpoint,
[isolated installation, ABI, cache, debug, ASan and TSan checks](../reachability-2026-10-17/README.md).
Frozen-bootstrap compatibility and remaining optimisation work are separate
acceptance tasks.
