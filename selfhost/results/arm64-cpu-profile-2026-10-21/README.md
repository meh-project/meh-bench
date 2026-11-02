# Calibrated ARM64 compiler CPU profile

Storage status: the historical temporary raw recording/export archives are now
missing; see the [retention notice](../evidence-retention-2026-10-21.md).
Committed summaries and verification receipts remain; checks below describe
the evidence when it was produced, rather than current raw-archive availability.

This analyses the already-recorded normally optimised, unstripped cache18
compiler, whose compiler/std sources match correctness baseline `9e3e7951`.
It predates return-cleanup sharing. It is a root-compiler CPU profile, excluding
external assembler/linker/LLVM worker CPU, not another throughput sample or a
profile of the return-cleanup candidate. The candidate's separate
[phase and process-tree evidence](../arm64-return-cleanup-2026-10-21/README.md)
still identifies direct emission and reachability as its largest remaining costs.

## Calibration and coverage

The existing probe checks CPU-hot functions, known caller chains, an idle phase,
an unused cold function and an independently specified checksum. The host sampler
records 11,985 running samples: 9,556 in hot A and 2,424 in hot B, with every hot
caller's expected chain resolved. One startup leaf has a raw address. The
compiler recording targets that same validated host profiler, with optimisation
enabled and no `--profile-symbols`; that flag would disable direct optimisations.
Recorded source/producer/output identities and before/after trace hashes pass.

The compiler export has 91,750 running samples and 91.750 seconds of sampled
weight. Forty-two samples (0.046%) have an explicit missing-backtrace marker.
Their 42 milliseconds stay in the denominator and an unavailable category; one
other leaf is an unresolved raw address. Known functions are not credited with
those samples. Only the uniquely selected root `time-profile` table is analysed.

## Remaining costs

Inclusive percentages overlap and must not be added. Self percentages identify
the sampled leaf, rather than its callers.

| Function | Inclusive CPU weight |
| --- | ---: |
| `arm64ExprType` | 31.98% |
| `strings.HasSuffix` | 25.98% |
| `arm64DeclaredType` | 21.18% |
| `arm64MarkReachableMemberCalls` | 12.46% |
| `arm64AllocateDecodedLocalHomes` | 10.46% |
| `arm64CollectionParametersBorrowed` | 6.32% |
| `arm64ForwardFunctionStackValues` | 5.71% |

The largest self entries are raw allocation (11.56%), allocator locking (8.76%),
byte-list release (7.75%), concatenation (7.09%), raw freeing (7.00%) and object
release (6.21%). [Top self entries](top-self.tsv) and
[top inclusive entries](top-inclusive.tsv) retain the exact weights. This points
to repeated string/container and lookup work, rather than proving that a
particular cache will be beneficial.

Source inspection supplies a bounded next experiment: `strings.HasSuffix`
converts both strings to fresh byte lists on every query, and `strBytes` really
allocates and copies their bytes. Both backends already support bounds-checked
byte indexing of strings. Compare boundaries directly without temporary byte
lists, preserving byte semantics, empty/longer-pattern cases, UTF-8 and embedded
NULs. Start with this allocation reduction before introducing type-query cache
invalidation rules or ownership-effect summaries. Extend the existing `strpkg`
test table; retain original cases, both backends and conservative failure checks.
Measure against the immediate return-cleanup predecessor, with three-generation
self-host and individual programme costs before promotion. A source change is
not justified by this profile alone.

For future amd64, the same scalar string matching and metadata-lifetime principle
can reduce compiler frontend work independently of instruction selection. Keep
architecture legality and register constraints in amd64's own module. No amd64
implementation or measured amd64 gain is established here.

## Analysis cost and evidence

The original whole-document XML helper reached an observed 4,217,920 KiB RSS
and was terminated; it did not complete. The streaming replacement completes
the 54 MB export in 58.98 seconds with 140,296,192 bytes peak RSS (133.8 MiB).
These are analysis-tool resource observations, not compiler memory savings.
The reader interns referenced frames/backtraces and drops unused XML metadata.

All four reports match the full calibrated probe's original DOM reports byte
for byte. A two-row reference-bearing control also matches. Nine table-driven
malformed schema, ID, reference, process, state, weight, frame and document cases
reject with labelled errors. An explicit missing-stack control proves that its
sample weight remains in the total and unavailable category. No compiler build
or permanent test entrypoint was added. The first large streaming attempt
rejected the valid missing-stack marker; its failed log and helper are preserved.
An initial truncated-document control expected a later validation error, while
the XML parser correctly rejected the document earlier; its expected diagnostic
was corrected. These failed attempts are not reported as successful analyses.

The evidence archive has 184 payloads, independently extracted and checksum-
verified. It retains exported CPU XML, all summaries, calibrated inputs and
controls, failed attempts and source/producer/trace identities. Compiler images,
caches and native trace bundles are omitted; their recorded identities and the
original native recordings remain outside Git. Raw host metadata stays outside
Git; only selected function tables, coverage and resource counts are checked in.

- Archive: `cpu-analysis-evidence.tgz`, 3,707,027 bytes, retained outside Git.
- SHA256: `240d950954f561d90cb6234ee79d7904757dc20830f815b9fb87bc723565a8f1`.
