# Reuse decoded fields for ARM64 register discovery

Promoted source `2107a54d` (isolated candidate `484c29f7`) scans
existing immutable instruction fields instead of making six punctuation-replaced
copies of every instruction, splitting whitespace again and allocating per-token
period splits. Seven pairs show **8.63% less compiler build time**, with unchanged binary size and effectively unchanged kernel peak memory. Acceptance and final main verification are recorded below.

The retained calibrated post-suffix/pre-qualified-name CPU profile attributes
8.72% inclusive root weight to `arm64LocalUsedRegisters`, within the allocator's
13.94%. CFG construction is 0.97%, liveness 0.05% and colouring 0.002%. These
nested weights overlap; they identify a target rather than predict a saving.

The scanner preserves commas, brackets, writeback and braces as token boundaries,
uses the prefix before the first period and retains the existing register-identity
parser. Opaque instructions, opcodes and comments still contribute conservative
reservations. Existing whitespace splitting is reused from decoded fields.
Register spelling quirks, aliases, reserved registers and bank order stay the
same. Both production callers receive decoded instructions; no instruction text,
operands, frame effects or stored decoded facts are mutated.

The allocator keeps its 64-local/8,192-operation limits, conservative fallbacks,
colouring and spill decisions. Working storage remains local to the function.
No backend cache revision, FP lowering, public/runtime ABI, ownership summaries,
virtual expression allocation, REV or MADD changes are included.

## Correctness checkpoint

One combined temporary fixture builds the actual four machine-helper modules,
the complete existing allocation fixture and an extracted exact predecessor
register-discovery oracle through direct ARM64 and LLVM. Both builds pass:

- All existing CFG/liveness/coalescing/pressure/rematerialisation, register/frame,
  mutation-cache and budget-fallback checks.
- A consolidated 14-row reservation table and six parameterised punctuation
  cases, replacing the two prior standalone bank checks. New cases cover packed
  unknown operands, comments, whitespace, first-period handling, malformed names,
  octal/hex/signed identity parsing, zero-register views and complete bank use.
- 83,032 temporary oracle comparisons: every pair of byte-valued boundaries
  (65,536), plus 17,496 combinations of register classes, numeric forms and
  suffixes. Complete reservation maps and ordered available banks match, including
  the empty map key from non-register tokens. Binary/NUL/high-byte boundaries
  are constructed from byte arrays.

Only the existing allocation fixture is extended permanently. Its controller
still has two backend builds; the temporary oracle is combined with those
fixtures rather than adding another permanent controller or separate pair of
semantic builds. Source, fixture, producer and driver closing hashes pass.

Three fresh static self-host generations also pass, using generic ARM64/neon,
`-O2`, one worker/shard and a consistent active cache pathname with fresh contents
per generation. Normalised first/second images match, proving predecessor versus
candidate code-generation equivalence for this complete compiler input; the usual
second/third fixpoint also matches. Frontend reachability validation and closing
source/producer/driver/revision guards pass. Stage durations are diagnostic,
not a controlled throughput comparison.

| Producer | Bytes | SHA-256 |
| --- | ---: | --- |
| Immediate cache-hash predecessor normal self-host | 8,904,816 | `bc55db588252248821bd6cc10b71f0e648437b8f65281aca59b087b9f277dfde` |
| Candidate normal self-host | 8,904,816 | `b9bf2703b77c68b6089b93bb4844524beff087c39f80cd41a4c8dca0a47fe681` |

The focused and first self-host builds use verified unstripped main producer
`cea053ead1bde852f9d32669e470dfbaecd75a3c46845fb529477d06467fdf1b`.

The thirteen prepared workload fixtures, original sources, stdlib and retained
images passed their recorded identity checks before reuse. Fresh builds through
both the immediate predecessor and candidate are byte-identical for every
workload and also equal the retained compatible reference images. All 39
predecessor/candidate/LLVM executions match expected stdout with empty stderr.
Closing fixture/source/stdlib/image/producer/driver/revision guards pass.
See [individual workload results](programme-equivalence.tsv). Identical images
retain the same instructions, loaded sections and stack frames; no new runtime
speed or RAM cohort is claimed for them.

Seven alternating whole-compiler pairs are complete against the immediate cache-hash predecessor. Separate resource diagnostics and acceptance follow below.

For future amd64, reuse decoded operand information to avoid repeated text work,
while keeping its own register identities, aliases, implicit effects and clobbers.
Do not transplant ARM64 token-to-register rules. Raw scripts, exact fixtures,
logs, manifests and useful images remain in ignored local evidence under
`.bench-work/evidence/arm64-register-field-scan`; archive verification and retention
will be recorded after completed gates. Local evidence is not off-host backup.

## Further allocation audit

A read-only audit during the comparison found two separate telemetry limitations.
Compiler CLI actions use `diagnosticExit → exit`, bypassing normal telemetry
shutdown. In addition, `runtime/memory_stats.meh` has allocation/free, reuse,
map, lock and object reference-count counters, but no requested/live/peak-byte
metrics. Its report reads counters successively while allocating formatting
strings, so it is not a coherent pre-formatting snapshot. Restoring a shutdown
line alone would not establish heap-byte measurements. Future instrumentation
needs independent controls and clear separation of requested volume, live size
classes, pooled mapped chunks and RSS. No telemetry/runtime change is made here.

`syntax.Node.init` constructs five empty Node lists and a comment list. Each
has a 32-byte list header; the current allocator rounds its 48-byte request
including allocation header to a 64-byte class. That is 384 bytes in allocation
slots for six empty headers per node, before the Node itself and later backing
arrays. This is a per-node layout observation, not a measured total or promised
RAM saving. Replacing public empty fields with nil can alter nil observations
and alias mutation, so it is not a safe internal-only edit. Count actual retained
nodes/empty fields before proposing a separately reviewed representation change.
The retained profile attributes only 0.27% inclusive CPU to Node initialisation.

Type caching has a concrete mutation hazard: `arm64DeclaredType` obtains a type
recursively and mutates `nullable` or `ownership` for optional/shared qualifiers.
Blindly sharing canonical descriptors could contaminate other uses. Preserve
existing fresh-object behaviour unless copying/immutability and metadata lifetime
are proved. Lower-risk CPU leads remain prefix/search conversions; refresh caller
attribution after the current measured step before choosing between those and
search-table construction. These audits also apply to future amd64 compiler work.

## Seven alternating complete compiler-build pairs

Both normal self-host producers build the same frozen candidate compiler/stdlib
input, with generic ARM64/neon, balanced optimisation, full static runtime/stdlib,
one worker/shard and no tracing. No other build, profiler or memory observer ran
concurrently. Initial fresh dependency-cache observations are kept separate;
there is no physical cold-filesystem claim.

| Pair | Predecessor seconds | Candidate seconds | Paired change |
| --- | ---: | ---: | ---: |
| 1 | 58.69 | 53.86 | −8.230% |
| 2 | 58.75 | 53.33 | −9.226% |
| 3 | 59.04 | 53.28 | −9.756% |
| 4 | 57.94 | 52.94 | −8.630% |
| 5 | 58.41 | 53.43 | −8.526% |
| 6 | 58.07 | 52.87 | −8.955% |
| 7 | 57.46 | 53.06 | −7.658% |

Median paired wall-time change is **−8.6296%**, with a 95% seeded bootstrap
interval of −9.2255% to −8.2297% (10,000 resamples, seed 20261019, existing
verified summariser). Separately calculated wall medians are 58.41/53.28 seconds;
their ratio is a different statistic. Median user time is 53.63/48.90 seconds,
system time 4.05/3.69 seconds. These results use the immediate predecessor and
current frozen input; do not combine percentages with earlier phases.

Median job peak RSS is 841,728,000/841,744,384 bytes (802.73/802.75 MiB), a 16 KiB
increase that is effectively unchanged. No useful RAM reduction is demonstrated.
Initial fresh-cache observations are 71.98/66.79 seconds, both 890,339,328 bytes
RSS, without repeated cold observations or a physical-cache claim.

All sixteen compiler outputs are **8,922,192 bytes** and have identical normalised
content. Raw runtime objects repeat within each producer and agree across
producers after the established exact wrapper-filename cache-key normalisation.
Frontend validation and closing source/tool/producer/revision/worktree guards
pass. Summary inputs also pass closing hashes. This output policy is distinct
from the normal self-host producer size reported above.

See [individual measurements](compiler-samples.tsv), [paired statistics](compiler-paired-summary.tsv)
and [normalised output hashes](compiler-output-hashes.tsv). Separate phase/root/tree diagnostics and kernel-peak confirmation are complete below. No heap or generated-programme
runtime improvement is claimed; all thirteen workload images are unchanged.

## Additional controls and sampled peak investigation

Existing stack-migration controls pass through direct ARM64 and LLVM for debug,
none and aggressive optimisation, covering nested calls, stack growth, suspension
and single-worker operation. The guarded gzip family passes native, LLVM and
native-coroutine rows (14,504 cases each), with zero-leak controls. Existing
cancellation and scoped-owner cancellation fixtures pass both backends with
one/four workers and small arenas. The already focused allocation/frame fixture
was reused, avoiding another redundant pair of builds. Supplemental executions
of its retained direct/LLVM images with leak checking report zero objects and
bytes never freed, while preserving the expected 83,032-case/unit stdout. This
is a resource-lifetime check, not a heap-peak or allocation-volume measurement.

Separate phase/root/tree profiling passes observer controls, frontend validation,
normalised output equality and closing input/source/tool/revision/status guards.
These are one observation per producer, separately from ordinary timing:

| Observation | Predecessor | Candidate |
| --- | ---: | ---: |
| Diagnostic wall seconds | 74.44 | 68.12 |
| Job peak RSS bytes | 890,339,328 | 890,355,712 |
| Sampled root peak RSS bytes | 823,574,528 | 877,658,112 |
| Sampled process-tree peak RSS bytes | 973,160,448 | 975,945,728 |
| Samples | 646 | 598 |
| Executable bytes | 8,922,192 | 8,922,192 |
| Loaded section bytes | 8,691,843 | 8,691,843 |

The **54,083,584-byte sampled root increase** initially blocked promotion pending confirmation. The completed kernel-peak comparison below resolves that observation. The single periodic sampler may miss brief
peaks; the seven ordinary job-RSS pairs remain effectively flat. Neither source
can simply substitute for the other. All phase spans, exclusive totals and
unattributed gaps remain in the phase files. No heap gain is claimed.

### Calibrate a root kernel-peak observer

The Darwin-only [native observer](peak-tool/observe.c) launches one owned process
and uses a read-only task-name port with `MACH_TASK_BASIC_INFO.resident_size_max`.
It also records current resident size separately and obtains lifetime maximum
physical footprint through `proc_pid_rusage`. It does not inject into or modify
the compiler. Kernel maxima observed while the task remains available can retain
brief peaks that periodic current-RSS samples miss. Process teardown retries are
bounded, recorded and accepted only after an observed child exit; live query
failures remain errors. Wait4 job maxima are separate from root measurements.

The [consolidated controls](peak-tool/controls.rb) validate a freed 64 MiB pulse,
root/128 MiB child separation, independent self-task peak agreement, exit status
23 and invalid/missing commands. Twenty guarded-region teardown cases also pass;
four exercise the exact task/POSIX-exit race encountered by the first full-build
attempt. Source/tool/driver closing hashes pass. The original observer and failed
full-build record remain locally preserved, distinct from successful data.

The pulse control has about 68.5 MB kernel peak while periodic current samples
remain about 1.4 MB after its memory is freed. The child control retains about
1.4 MB root peak while wait4 includes about 135 MB from the child. See
[control measurements](peak-controls.tsv) and [teardown controls](peak-teardown-controls.tsv).
These controls demonstrate why neither periodic samples nor descendant-inclusive
job maxima establish the root peak alone.

To reproduce controls on Darwin, copy the two source files into an ignored work
directory, compile `observe.c` with Clang using
`-std=c11 -Wall -Wextra -Werror -O2 -o observe`, then run `ruby controls.rb` there.
The driver refuses to overwrite existing `controls-v2` evidence. No permanent CI
test entrypoint or additional Meh compiler build is introduced by these controls.

Fifteen alternating **fresh dependency-cache** memory pairs subsequently completed,
matching the original diagnostic flags and active cache/output pathnames. Each
new compiler image and runtime object set must match the original references.
Each case's cache and raw image are archived, independently extracted and fully
hash-verified before its scratch cache is removed. Original profile images and
caches are preserved; the top-level output is restored afterwards. These runs
are memory diagnostics, not additions to the ordinary seven-pair timing cohort.
Acceptance follows the completed confirmation below.

### Verify the missing shutdown line

A full-runtime compiler emits one opt-in memory-stat line on normal main return,
but none on successful or failed `check` actions that call `diagnosticExit`.
Status, stdout and non-stat diagnostics are unchanged with telemetry disabled
versus enabled. See [exit controls](telemetry-exit-controls.tsv). The first trial
used the built-in `version` subcommand, which returns normally and was therefore
an unsuitable explicit-exit control; it was replaced with actual check actions.
This confirms the exit-path limitation without changing compiler/runtime
behaviour, and still does not turn the existing count-only counters into heap
byte measurements.

## Fifteen-pair memory confirmation and acceptance

All thirty fresh-cache diagnostic builds pass. They match the original profiler's
compiler images, frozen input, flags, cache/output pathnames, one-worker policy
and phase tracing. Generated compiler content matches the original reference,
runtime objects repeat, and all closing source/tool/producer/revision/status
guards pass. The original top-level profile output is restored exactly.

| Kernel quantity | Predecessor median bytes | Candidate median bytes | Paired median change |
| --- | ---: | ---: | ---: |
| Root resident peak | 890,339,328 | 890,322,944 | −0.00184% |
| Root maximum physical footprint | 882,443,200 | 882,426,816 | 0.00000% |

These are effectively unchanged, not useful memory savings. Kernel root RSS
ranges are 890,339,328–890,355,712 / 890,322,944–890,339,328 bytes. The physical
footprint paired bootstrap interval is −0.001857% to +0.001857%. Individual kernel
resident peaks equal the wait4 job maximum in **all thirty cases**, accounting
for the full job maximum with the root alone in this workload. Root and job
quantities remain separate: the child-allocation control demonstrates why this
agreement cannot be assumed for arbitrary programmes.

Even the 10 ms native reader's periodic current-RSS maxima sometimes miss more
than 20 MB of the kernel peak. The original slower periodic samples likewise
failed to establish the true peak and produced the misleading 54 MB difference.
The kernel data and independent controls resolve that concern without changing
compiler/runtime code or claiming a heap reduction. The original sample values
remain in the report.

See [all memory pairs](memory-confirmation.tsv), [paired statistics](memory-paired-summary.tsv)
and [case cache/output archive identities](memory-cache-archives.tsv). Memory
bootstrap uses 10,000 paired resamples and seed 20261019. These fresh-cache
observations are a separate diagnostic cohort, not extra ordinary timing pairs
or physical cold-filesystem measurements.

Accept isolated source `484c29f7` for its **8.63% paired compiler-throughput
improvement**, unchanged normal producer/output sizes, effectively unchanged
warm and fresh-cache peak memory, exact register reservation equivalence,
three-generation fixpoints, thirteen unchanged workload images and lifecycle
controls. No backend cache revision or ABI change is needed. Final promotion
and fresh-main verification are recorded separately.

All thirty per-case caches and raw compiler images were independently archived,
extracted and hash-verified before their scratch data was removed. The complete
pre-promotion archive then passed independent extraction, all **1,301 payload**
hashes and closing originals checks. Archive SHA-256:
`8e17bacca0b17bcd0555e85e6e29152271d7dffabe9d7348689e395ea50811ea`.
After that verification only thirteen completed dependency caches and the
verification extraction were removed. Canonical producers, useful images, all
per-case archives, raw measurements, control sources/binaries and the complete
archive were retained locally at this checkpoint. Work-folder use stayed below 3 GB. Local evidence is
not an off-host backup.

## Main verification, test inventory and retention

Source `2107a54d` exactly matches isolated `484c29f7` for compiler/stdlib files.
A fresh full-static main build using generic ARM64/neon, balanced optimisation,
one worker/shard and retained symbols passes the frontend fixture and complete
existing allocation/frame unit through both direct ARM64 and LLVM. Closing
source/producer/driver/fixture/revision guards pass. No installed compiler or
shared library was replaced, and backend cache revision remains v20.

The useful unstripped main image remains **9,684,576 bytes**, SHA-256
`f3eae3e7f44bf43118f7981c4ca5f3a11f400564d5eda9f6761072a894013053`.
This matches its immediate predecessor's symbol-bearing size; normal self-host
producers remain 8,904,816 bytes. Keep strip/runtime policies separate.

The test inventory found that the same oversized 8,192-line function was built
twice in the allocation fixture. Test-only commit `daa87bd2` shares one immutable
budget string between cached and uncached decoder fallback cases, preserving all
assertions and the final-empty-line boundary. This exact fixture was used in the
fresh main two-backend verification above and is included in its archive. One
8,192-append setup loop is removed per execution; no test entrypoint/build is
added and no compiler assertion is dropped.

The **17-payload** promotion archive passed independent extraction, all payload
hashes and closing originals checks. Archive SHA-256:
`4710bb42dfafce4edcc42b7cece24431fa399b4b0bcd7228e6564a16c7b3669f`.
Only after verification were its completed dependency cache and verification
extraction removed. Nineteen exact SHA-identical owned binary copies were also
removed after the complete pre-promotion archive had been verified; canonical
counterparts, useful unique images, raw measurements and every per-case archive
were retained at that checkpoint, when work-folder use was below 2.4 GB.

Refresh calibrated CPU caller attribution using the retained new main image
before selecting further allocator work. Search/prefix conversions remain
candidates; type sharing must respect qualifier mutation. A possible memory
follow-up is compiler-private disposal of unused empty AST metadata lists, with
counts and alias/phase proof first, while preserving the public syntax constructor
and ABI. No such change is included in this promotion. Future experiment worktrees
can omit historical result bundles from their initial sparse checkout to avoid
copying large evidence files unnecessarily.

During the [signature-index follow-up](../arm64-borrowed-signature-index-2026-10-21/README.md),
all thirty per-case cache archives were independently extracted from the complete
archive above and checked against its manifest and the original copies. Those
188,358,526 bytes of exact duplicate archives were then removed to leave room for
new evidence verification under 3 GB. Every per-case archive remains recoverable
from the unchanged complete archive under `memory-confirm-v2/`; restore those
paths before rerunning checks that require them. Unique useful producers, raw
measurements and complete archives remain.

The later assembly-piece lifetime experiment removed additional exact copied
images only after independent extraction from the complete archive and matching
both originals and surviving canonical images. Per-file aliases are recorded in
its retention table. No unique useful normal/unstripped producer or sole output
was removed; restore copied paths before rerunning their original manifests.
