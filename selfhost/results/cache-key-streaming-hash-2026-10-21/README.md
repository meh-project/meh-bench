# Incremental cache-key hashing

Promoted source `32348213` (isolated candidate `64cf9f50`) removes the
repeatedly growing cache-key serialisation buffer. It feeds the same
length-prefixed fields into the existing hash in the same order. Hash arithmetic,
missing-file handling, compiler byte identity and relocation rules are preserved.
Individual string-to-byte conversions remain. No runtime or compiler ABI changes.

The calibrated post-HasSuffix profile attributed 2.95% of root CPU samples to
`cacheKey → strConcat`. This identifies a candidate allocation cost; it does not
predict the improvement. The seven-pair result below supports a compiler-throughput improvement.

## Correctness checkpoint

- One temporary fixture, built with direct ARM64 and LLVM, compares the actual
  extracted predecessor and candidate implementations against independent Ruby
  hash/serialisation expectations: 17 binary/UTF-8/boundary vectors, 3,271 chunk
  partitions and 55 complete cache-key cases. These cover source ordering,
  missing versus empty files, read/error order, compiler contents, relocation,
  linker path, source version and mehk changes.
- Three fresh static self-host generations passed at a consistent active cache
  pathname, using generic ARM64/neon, one worker/shard and `-O2`. Generations two
  and three have identical normalised compiler content; the existing frontend
  reachability fixture passes. Source, driver and producer closing guards pass.
- Existing transitive-cache assertions pass: initial build, warm hit and rebuild
  after a transitive module edit. Existing binary-path assertions pass through
  LLVM: byte-identical compiler relocation, relocated stdlib IR, warm hit,
  executable-mode restoration and mehk invalidation.
- Existing non-fatal publication assertions pass through LLVM with an embedded
  runtime: an unavailable cache warns without preventing either initial output
  or replacement output from running.

The cache controllers reuse existing fixtures and assertions, substituting the
verified prebuilt compiler for redundant self-builds and explicit static flags.
The relocation test copies the actual compiler, without a wrapper. No permanent
new test entrypoint or installed compiler/library changes were introduced.

An initial fixture used an unsupported backslash-zero escape, which the
independent oracle detected; constructing the NUL from bytes corrected the
fixture. The first publication attempt used direct static runtime preparation,
which requires a writable cache before publication. Its expected setup failure
was retained; LLVM embedded-runtime coverage reaches the intended publication
failure without that dependency. The generator and publication script changed
for this rerun; the original manifest's other nine entries still verify, and a
fresh publication manifest verifies the revised inputs. These setup failures are
not reported as successful compiler tests.

| Producer | Bytes | SHA-256 |
| --- | ---: | --- |
| Immediate predecessor normal self-host | 8,904,816 | `5ebeaa596f8dce3a7b432709a2cedc82d6ee10d84a7d754258439f83820acc68` |
| Candidate normal self-host | 8,904,816 | `bc55db588252248821bd6cc10b71f0e648437b8f65281aca59b087b9f277dfde` |

The focused fixture was compiled by the verified unstripped main producer
`81dcb0aec3e638e9582ecb1e13ad3d92444a5319906ad65f21c6e31dc22dcb90`.
Different compiler bytes intentionally produce different artefact keys; key
compatibility comparisons inject the same byte identities into both algorithms.
No cache revision or hash format changes are needed.

Raw scripts, manifests, logs and binaries are retained locally in ignored
`.bench-work/evidence/cache-key-streaming-hash`. The verified pre-promotion archive covers all preceding gates and measurements. Separate phase and process-tree memory diagnostics are complete; the assembler follow-up below resolves the sampled tree-peak concern. No heap or generated-programme runtime improvement is claimed.

The allocation strategy also applies to a future amd64 compiler; it depends on
preserving byte serialisation, rather than ARM64 instruction selection.

## Next allocator lead

A read-only audit of the same calibrated profile attributes **8.72% inclusive
root CPU** to `arm64LocalUsedRegisters`, within the allocator's 13.94%. These
weights overlap. CFG construction is 0.97%, liveness 0.05% and colouring 0.002%,
so register-use discovery is a stronger first target than changing those
algorithms. This is attribution, rather than a predicted speed-up.

Register discovery currently performs six punctuation-replacement passes over
every instruction, followed by `Fields` and per-token `Split`, despite already
receiving decoded fields. A bounded follow-up can scan those immutable fields,
preserving the same punctuation boundaries, first-dot suffix handling, register
identity parser and conservative reservations for unknown instructions. Keep the
64-local/8,192-operation limits and allocation decisions unchanged. Extend the
existing allocation-unit fixture's register-bank cases within its two backend
builds, rather than adding a test controller. Require output equivalence before
measuring. Future amd64 can reuse the decoded-operand approach with its own
register identities and implicit effects. No implementation is included here.

## Seven alternating compiler-build pairs

Both producers build the same frozen candidate compiler/stdlib sources with
normal tracing disabled, generic ARM64/neon, balanced optimisation, full static
runtime/stdlib and one worker/shard. No other benchmark or build ran concurrently.
Initial fresh dependency-cache observations are separate from warm pairs; this
is not a physical cold-filesystem measurement.

| Pair | Predecessor seconds | Candidate seconds | Paired change |
| --- | ---: | ---: | ---: |
| 1 | 55.52 | 53.94 | −2.846% |
| 2 | 54.41 | 52.46 | −3.584% |
| 3 | 55.33 | 53.71 | −2.928% |
| 4 | 55.10 | 54.13 | −1.760% |
| 5 | 55.20 | 53.77 | −2.591% |
| 6 | 55.20 | 54.04 | −2.101% |
| 7 | 55.73 | 53.80 | −3.463% |

The median paired wall-time change is **−2.8458%**; the existing seeded bootstrap
(10,000 resamples, seed 20261019) gives a 95% interval of −3.4631% to −2.1014%.
The separately calculated wall-time medians are 55.20 and 53.80 seconds; their
ratio is a different statistic. Median user time is 52.40 → 51.91 seconds and
system time 3.09 → 2.11 seconds.

Median job peak RSS is 841,646,080 → 841,629,696 bytes, a 16 KiB difference
(802.66 → 802.64 MiB). This is effectively unchanged, not a useful RAM reduction.
Initial fresh-cache builds take 65.92/64.08 seconds, both 890,257,408 bytes RSS.
No heap byte or allocation-volume measurements are available.

All sixteen outputs are **8,922,192 bytes** and have identical normalised content.
This is the frozen candidate source's full-runtime compiler output, distinct from
the normal self-host producer size above. It is 48 bytes larger than the previous
phase's differently sourced output; that is not a difference between the two
producers in this comparison. Raw runtime objects repeat within each producer
and agree across producers after the existing exact wrapper-filename cache-key
normalisation. Frontend checks and all closing source, tool, producer, revision
and worktree guards pass. Summary input hashes also close successfully.

See [individual measurements](compiler-samples.tsv), [paired statistics](compiler-paired-summary.tsv)
and [normalised output hashes](compiler-output-hashes.tsv). Different compiler
bytes intentionally partition artefact keys. No generated-programme speed-up or
fix for the separate dynamic-stdlib duplication issue is claimed.

## Separate phase and memory diagnostics

Both diagnostic builds passed observer controls, frontend validation, normalised
output equality and closing input/source/tool/revision/worktree guards. They use
phase tracing and a nominal 50 ms process observer, separately from ordinary
throughput measurements. They are one observation per producer.

| Observation | Predecessor | Candidate |
| --- | ---: | ---: |
| Diagnostic wall seconds | 68.49 | 67.04 |
| Job peak RSS bytes | 890,273,792 | 890,241,024 |
| Sampled compiler peak RSS bytes | 840,777,728 | 838,565,888 |
| Sampled process-tree peak RSS bytes | 977,502,208 | 1,007,550,464 |
| Samples | 644 | 634 |
| Executable bytes | 8,922,192 | 8,922,192 |
| Loaded section bytes | 8,691,962 | 8,691,962 |

The **30,048,256-byte tree-peak increase** was initially retained as an unresolved diagnostic
observation. At each tree maximum the compiler is approximately 795.6 MB; the
external `llvm-mc` child is 181,862,400 versus 211,943,424 bytes. The candidate
sample catches the assembler at process exit (`(llvm-mc)`); snapshots can miss
brief peaks and summing RSS can count shared pages repeatedly. This attribution
does not by itself prove harmless sampling variation. Promotion was held while assembly/argument capture and fifteen alternating standalone assembler pairs checked the external-tool observation; the result follows below. Neither job peak RSS nor the seven-pair
ordinary cohort demonstrates a compiler memory regression or useful reduction.

Reachability is 4.924/4.912 seconds, validation 0.981/0.983, direct emission
34.121/34.128 and assembly 6.181/6.150 in these diagnostic runs. These phases are
essentially unchanged; they do not account for all elapsed time. Full phase spans,
exclusive totals and unattributed gaps remain in the accompanying phase files.
No heap bytes or allocation volume are available: compiler exit precedes runtime
telemetry shutdown, so incomplete allocation counters remain disabled.

## Assembler peak investigation and acceptance

Both producers' assembly and assembler argument arrays were captured without
compiler source changes. The assembly is byte-identical (SHA-256
`7887f4fbfeae4035c69988578044dc6dccb0fe36ccfb046e2b660dd9999c8fa8`);
arguments agree after substituting only temporary input/output filenames. The
same real `llvm-mc` is then invoked with a consistent input/output pathname,
two warmups and fifteen alternating standalone pairs. These are an external-tool
sampling control, not another compiler performance cohort.

All thirty objects have SHA-256
`33beccf0fd7af526e7a56444264045db85d8880945348799bded9d7ae90986a9`.
Median assembler peak RSS is 212,549,632/212,631,552 bytes; ranges are
211,959,808–214,138,880 / 211,910,656–214,269,952 bytes. Every observation exceeds
the predecessor profile's 181,862,400-byte child sample. With equal assembly,
flags and root RSS at the original tree maxima, this supports a missed brief
assembler peak in the original baseline sample, rather than a confirmed
compiler-memory regression. The original higher tree observation remains in
the report. Median standalone wall time is 6.08/6.11 seconds; no tool speed-up is
claimed for identical input. Source, tool, driver and producer closing hashes
pass. See [assembler samples](assembler-samples.tsv) and [summary](assembler-summary.tsv).

Accept the isolated source change for its 2.85% paired compiler throughput
saving, unchanged producer/output sizes, effectively unchanged ordinary peak RSS,
exact key compatibility, actual cache behaviour and self-host fixpoint. No
runtime/ABI or backend cache revision change follows. The source matches isolated commit `64cf9f50`; fresh main verification is recorded separately below.

The complete pre-promotion archive contains 461 payload files. Independent
extraction, every extracted payload checksum and closing originals checks pass.
Archive SHA-256:
`e02866b5ef948de7591d46d9024e21eaf8c122617508eb61eff9c0222ba754f1`.
Raw host/process metadata stays in ignored local evidence. This is local retention,
not an off-host backup. Completed dependency caches and the verification copy may
now be trimmed; canonical producers and useful images remain.

## Main verification and retention

Source `32348213` is an exact promotion of `64cf9f50`; compiler/stdlib source
equivalence passed. A fresh full-static main build with generic ARM64/neon,
balanced optimisation, one worker/shard and retained symbols passed the frontend
fixture and the existing transitive-cache initial-build/warm-hit/edit sequence.
All producer/driver/source/revision closing guards pass. No installed compiler
or shared library was replaced. Backend cache revision remains v20.

The useful unstripped main image is retained at 9,684,576 bytes, SHA-256
`cea053ead1bde852f9d32669e470dfbaecd75a3c46845fb529477d06467fdf1b`.
Its 176-byte increase over the previous symbol-bearing main image is separate
from the unchanged normal self-host producer size and equal frozen-input output
sizes reported above. Do not compare different strip/runtime policies as a
compiler-size regression.

The 15-payload promotion archive was independently extracted, every payload hash
verified and closing originals checked. Archive SHA-256:
`042fd12c8155e6b189a8524e10627355eeaf86bf26cab2c641dc0c9c3ce9ab1e`.
Only after verification were the eleven completed pre-promotion dependency caches,
the promotion dependency cache and verification extractions removed. Unique
producers, useful images, captured assembly and both archives remain locally.
The work folder is below the 3 GB limit. No permanent test entrypoint was added;
cache controllers reused existing assertions with redundant compiler self-builds
removed for this verified-prebuilt run.

The next bounded allocator candidate remains the register-discovery audit above.
There is no REV/MADD revival, storage widening, ownership summary or virtual
expression allocation in this phase.

During the deferred-write follow-up, the two exact `assembler-check/baseline/`
and `assembler-check/candidate/` copies of `main.s` were independently extracted
from the verified complete archive and checked against both originals and the
surviving canonical `assembler-check/input.s`. Those 94,603,692 duplicate bytes
were then removed to leave evidence-verification room under 3 GB. Canonical
assembly, raw measurements and complete archives remain; restore the copied
paths from the archive before rerunning old manifests that reference them.

The later assembly-piece lifetime experiment removed additional exact copied
images only after independent extraction from the complete archive and matching
both originals and surviving canonical images. Per-file aliases are recorded in
its retention table. No unique useful normal/unstripped producer or sole output
was removed; restore copied paths before rerunning their original manifests.

The later post-prefix CPU profile independently extracted the canonical
47,301,846-byte `assembler-check/input.s` from this unchanged complete archive,
checked its hash against both the archived manifest and original, then removed
the raw copy to keep the work folder below 3 GB. The complete archive remains;
restore this member before rerunning original assembler-input manifests. See
the [retention table](../arm64-cpu-after-prefix-2026-10-21/old-assembly-retention.tsv).
