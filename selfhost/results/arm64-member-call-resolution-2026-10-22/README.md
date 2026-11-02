# Avoid speculative member-resolution work

Main accepts the exact validated source from **`7b50df8d`** after seven paired
builds show **2.09% less compiler build time**, unchanged output and effectively
unchanged RAM. The
[fresh accepted-compiler profile](../arm64-cpu-after-local-reads-2026-10-22/README.md)
selects function-field resolution at 7.60% inclusive root CPU. The candidate
shares the existing member-global predicate without constructing a getter,
constructs the normal Node only after a callable field is confirmed, and reuses
the resolved StructInfo for the field scan. Ordinary calls avoid an unused Node
and its six empty collection headers. Later queries still resolve descriptors
freshly; no mutable-type cache, public constructor/layout or runtime ABI changes.

Only three ARM64 processing files change. Cache revision stays **v21**, contingent
on unchanged generated output, verified below. No overall memory gain is claimed.
The public Node constructor and its observable empty-list aliases are unchanged.

## Initial semantic checks

The fresh unstripped experimental compiler builds and passes the existing frontend
fixture. Existing collection and mixed-ownership callback fixtures pass on native
ARM64 and LLVM, including field/global/closure calls, ownership and exact zero-leak
output. No permanent fixture/controller is added.

The initial temporary controller guessed the mixed fixture's banner incorrectly.
The comparison failure and original expected/actual outputs remain. Canonical
expectations are then extracted from the existing test controllers; native images
and completed executions are reused, and only pending LLVM checks are run. All
original/resume/controller/source/producer/revision/status guards pass. The
unstripped initial producer SHA-256 is
`e757442b25f17ed16b7c2ed2bfc876c5383a7d84c48675224934150783a3ad69`.

A batched oracle copies actual predecessor/candidate pure lookup bodies into a
minimal state model using the real syntax Node. Accepted direct and LLVM builds
pass **1,944 contexts** for name/member/other forms, zero/one/two receiver parts,
local owner/member shadowing, present/missing globals and matching/other/empty
module ownership. Synthetic-member probing matches the original predicate.
Qualified/short/missing class descriptors, duplicate/empty field names and nil
field descriptors also pass. Two builds cover the table; no per-case compilation
or permanent assertion is added. This supplements actual callback integration
checks rather than replacing them.

## Unchanged-output verification

Three fresh full-static generic ARM64/neon generations pass with one worker/shard
and fresh cache contents at a consistent active pathname. Both first/second and
second/third normalised content match. The predecessor and candidate therefore
emit the same compiler for this frozen input. Frontend and closing source,
producer, driver and revision guards pass. Diagnostic walls are 51/51/51 seconds;
these rounded cold-cache observations are not a controlled performance cohort.
Normal third-generation producer SHA-256 is
`0ae1b7c348755d4867f404da8f2668eee9c4f810c0dab947c837fd14a5a347e9`.

All **thirteen** workload images also match the accepted owning-local predecessor
under the existing narrow UUID/signature/exact-runtime-wrapper-key normaliser.
All final accepted/candidate/LLVM semantic executions pass exact stdout and empty
stderr. Prepared inputs, retained images and source/controller/archive identities
are authenticated before reuse and close afterwards. Standard-library and LLVM
emitter sources match, so existing accepted LLVM controls are reused. No runtime
cohort is warranted for code/data-identical programmes.

The first eight images match directly. Syntax initially differs: equal text size,
but 32 extra constant bytes from five runtime/float source-path strings under the
longer experimental stdlib checkout name. The original image and failed strict
comparison remain. Rebuild only syntax using the accepted identical stdlib source
at its original pathname, then finish four pending workloads there. All thirteen
match without broadening normalisation or changing compiler code. These controlled
pathnames matter even with debug info disabled. The prior owning-local report's
syntax section reduction is an observed total including diagnostic-path bytes,
not a pure instruction-size estimate; its fixed-input compiler throughput result
is unaffected.

After all remaining builds/runs pass, the completion script's CSV-prefix check
fails on a Ruby Table/Row conversion. The finaliser checks the original eight-row
prefix against its recorded SHA, rechecks all thirteen existing canonical images
and 39 semantic outcomes, and closes original/completion/finaliser source and
producer identities. No further compilation or execution is repeated. These
controller/setup issues are retained separately from compiler correctness.

## Acceptance and amd64 lead

Three-generation static self-host, thirteen strict programme-image comparisons,
actual callback and batched pure-lookup oracles, seven complete compiler pairs,
separate calibrated memory/phase profiles and existing allocation/frame, gzip,
stack-growth/suspension and cancellation gates all pass. The measured throughput
benefit justifies promotion with effectively unchanged root memory, unchanged
programme sizes and no public/runtime ABI or target-output change. Cache v21 stays.

Future amd64 can share compiler-level predicate reuse and deferred speculative
AST construction while preserving its own resolution/fallback and output checks.
No amd64 result, virtual expression allocation, ownership-effect summary or object
writer integration is introduced. Main now also retains this bounded processing improvement.

Local raw evidence is `.bench-work/evidence/arm64-member-call-resolution`.

The initial archive contains 459 entries including both manifests, SHA-256
`c80e5ce70d2fb000c6707fb5dac4ab934d3a52f09a575217d56e9805396501c5`.
Independent extraction verifies every size/hash, full consumption and closing
original. Only then are six completed caches and 84 derived normalisation files
retired. Useful normal/unstripped producers, three self-host images, matched and
initially path-sensitive workload images, controls and failed/final controller
records remain. The original eight-row table prefix is preserved for historical
completion guards. Restore retired paths before replaying manifests. Retention
is local, not off-host backup. Work-folder usage is 2,879,397,888 bytes.

## Seven paired compiler builds

All sixteen complete builds pass: two fresh-cache observations, then seven
serial alternating warm pairs on identical frozen `7b50df8d` input. The accepted
`41c7c763` and experimental `0ae1b7c3` normal producers use fixed active cache,
output and TMPDIR paths, independent cache contents, explicit generic CPU/neon,
balanced/full-static libraries and one worker/shard. No concurrent benchmarks,
tests or profiling. Source, producer, tool, revision and worktree guards close.

| Warm pair | Order | Accepted seconds | Candidate seconds | Change |
| ---: | --- | ---: | ---: | ---: |
| 1 | accepted → candidate | 39.94 | 38.96 | -2.45% |
| 2 | candidate → accepted | 39.81 | 39.14 | -1.68% |
| 3 | accepted → candidate | 38.76 | 38.26 | -1.29% |
| 4 | candidate → accepted | 39.06 | 38.19 | -2.23% |
| 5 | accepted → candidate | 39.16 | 38.34 | -2.09% |
| 6 | candidate → accepted | 39.49 | 38.26 | -3.11% |
| 7 | accepted → candidate | 39.82 | 39.02 | -2.01% |

Median paired change is **−2.093973442%**, seeded paired-bootstrap interval
**[−2.453680521%, −1.682994223%]**. Separate wall medians are 39.49 / 38.34
seconds; user-time medians 35.72 / 34.78. Warm job-peak medians are
841,515,008 / 841,531,392 bytes: +16,384 bytes, effectively unchanged. This
is the time command's job observation, not a heap or process-tree measurement.

Fresh-cache observations are 51.27 / 50.36 seconds and both 890,519,552-byte
job peaks; they are kept separate and do not mean physically cold storage.
Every output is **8,889,472 bytes**, identical under the unchanged normaliser.
Raw runtime objects repeat within each producer; cross-producer runtime objects
match after only the exact wrapper-filename cache-key normalisation. Frontend
checks pass after every build. The pinned summariser is unchanged at
`8c1253d653de0630c8b5b3482020374bb8e59d3cf893bfad7ebff386c8017719`.
See [raw samples](compiler-samples.tsv) and [paired summary](compiler-paired-summary.tsv).

The first measurement invocation stops before any build because its relative
controller pathname becomes invalid after changing directory. That preflight
record remains; the unchanged driver then runs successfully via its absolute
pathname. No incomplete measurements are pooled. Separate calibrated
memory/phase diagnostics and final relevant gates then pass, as recorded below.

Before timing, 1,598 duplicate reports from each of two old experimental
checkouts were independently archived, extracted and checked by size/SHA with
closing-original checks. Existing archive copies also match readable canonical
main copies. Only then are report directories reversibly omitted through Git
sparse checkout, preserving previous patterns and all useful unique compilers.
Archive SHAs: signature checkout
`1db39525b80094ee08c4f50fb27bd2b8b1427167431d6613f7cc745e6a782b3c`,
deferred-Writefile checkout
`93773108dba5aa040ee17ec8c289f6493ca8c75e1c256b917fe309cfb660c657`.
The initial retention attempt encountered already-sparse missing paths and
stopped before removal; the retained derivative selects only materialised
tracked copies. Latest work-folder usage is 2,707,853,312 bytes, below 3 GB.

## Separate phase and memory diagnostics

The retained native observer is authenticated against its independent archive.
Fresh controls pass independent self peaks, freed 64 MiB allocation-pulse
retention, exclusion of a 128 MiB child's allocation, exit-status propagation,
twenty mapped-region teardown cases and malformed/missing commands. Periodic
process-tree observer controls also pass before compiler profiling. Four compiler
runs have consistent fresh/warm output, monotonic kernel peaks, full native
sample coverage and matching root/wait4 peak records. Input identities close.

| Observation | Accepted bytes | Candidate bytes |
| --- | ---: | ---: |
| Fresh kernel root peak RSS | 890,535,936 | 890,486,784 |
| Fresh kernel root peak physical footprint | 882,672,576 | 882,639,808 |
| Warm kernel root peak RSS | 841,515,008 | 841,531,392 |
| Warm kernel root peak physical footprint | 834,143,168 | 834,126,784 |
| Fresh periodic sampled tree peak | 983,990,272 | 971,816,960 |
| Same-input output file size | 8,889,472 | 8,889,472 |
| Same-input loaded section bytes | 8,654,782 | 8,654,782 |

These are separate labelled diagnostic observations, not a repeated memory cohort.
Root peaks are effectively unchanged. The sampled tree's approximately 12 MB
lower candidate peak does not establish a RAM saving: snapshots can miss spikes,
shared pages can be counted twice and external assembler timing differs. Heap
bytes and allocation volume remain unavailable. No overall RAM saving is claimed.
See [native memory](native-memory-summary.tsv) and [periodic/section summary](resource-summary.tsv).

| Fresh diagnostic target phase | Accepted ms | Candidate ms |
| --- | ---: | ---: |
| Source/dependency preparation, exclusive | 2,390 | 2,422 |
| Analysis, inclusive | 4,334 | 4,330 |
| Analysis, exclusive | 1,945 | 1,908 |
| Reachability | 4,879 | 4,608 |
| Validation | 995 | 924 |
| Direct emission | 18,510 | 17,482 |
| External assembler | 6,301 | 6,324 |
| Native sources | 380 | 400 |
| Link | 111 | 106 |

Phase timestamp extents are 49,308 / 48,323 ms, not additional throughput samples.
Nested inclusive costs overlap. These single diagnostic runs suggest where the
saving occurs; only the separate seven-pair cohort supports the throughput claim.
Existing allocation and machine/frame families pass on both backends. Final
coroutine/gzip/cancellation completion and fresh-main checks follow below.

## Final correctness, promotion and retention

All final gates pass serially: existing allocation and machine/frame families on
both backends, stack migration under debug/none/aggressive on both backends,
14,504 guarded short-copy cases each under native/LLVM/native-coroutine, and
cancellation/waiter/scoped-owner cases under one/four workers with 1,280-byte
arenas. Temporary stack-test directories are removed by their controllers.
No new permanent fixture, assertion or test entrypoint is added.

The 482-entry completed measurements/validation archive is
`39694069f31d3d2cf2db90a0d2bef574efe0ea6187d5830b3be7461a4e9248ae`.
Independent extraction checks each payload's size/SHA, full consumption and
closing originals before six completed caches are retired. Unique producers,
raw images/observations and failed/final controllers remain; restore retired
paths before historical replay. This is local retention, not off-host backup.

The exact frozen compiler/stdlib source builds freshly on main. Frontend and
collection/mixed-ownership function-value families pass native and LLVM with
canonical stdout and zero-leak stderr. The promotion controller accidentally
reuses the preserved original wrong banner instead of the corrected canonical
expectation. Its failure remains; authenticated archive expectations verify the
completed native outputs, and only the two pending LLVM builds are then executed.
No compiler fix, native rebuild or native rerun is needed. All original/resume,
source/producer, revision and worktree identities close.

Fresh main unstripped producer SHA-256:
`d69155ce38caa067ef22f268536a02a5fd79b0f2f433f260b8ddfc0e68d65494`.
It is **9,635,904 bytes**, versus predecessor unstripped 9,635,808. The retained
normal generic self-host image is **8,872,208 bytes**, versus predecessor
8,872,160. These are separate source/path observations, not the fixed-input
8,889,472-byte balanced comparison outputs or a pure instruction-size estimate.
Root and installed compiler binaries remain untouched.

The next bounded optimisation should use refreshed accepted-compiler CPU
attribution. Current leads include remaining declared-type/name scans and stack
forwarding/register-identity processing; the prior profile's member-resolution
percentage is no longer a current cost estimate after this promotion. Do not
introduce mutable SType caches or widen storage. Historical gains use distinct
predecessors and must not be multiplied together.

The final 69-entry promotion archive, SHA-256
`8b03bfbf186a4c8f222e9b7d304208d7fe83aad15f6aae0478200845757211df`,
is independently extracted and checked per payload size/SHA with full stream
consumption and closing originals before its completed cache is retired.
The unique fresh-main unstripped producer remains. Work-folder usage after
retention is 2,772,291,584 bytes, below 3 GB.
