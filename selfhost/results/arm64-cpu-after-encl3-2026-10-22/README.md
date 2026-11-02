# Fresh ARM64 compiler profile after the Ennui diversion

Source `ff8375b9`. No optimisation is introduced by this checkpoint. The compiler
is rebuilt from accepted main using normal automatic runtime selection,
O2/balanced, generic ARM64/neon, static runtime/stdlib, one worker/shard and
retained symbols. The fixed workload builds the same compiler with full runtime,
O2/balanced/generic/neon/static, one worker/shard and its own warm dependency
cache. Root/installed compilers are untouched.

Producer SHA-256:
`3796d6c4931c468a0472931ba400c7093707e0203d008c4e1ad81f7b422d43fb`.
Its file size is 9,731,456 bytes; summed section extents are 8,727,878 bytes.
The fixed workload image is 8,957,296 bytes with section extents 8,741,679 bytes.
These policies differ: producer/file/section sizes are kept separate from
programme RSS, native root peaks and sampled process-tree totals.

## Calibration and integrity

Xcode Time Profiler 27.1 (27A9275) first records the authenticated existing native
probe. Independent recurrence checksum, 2:1 hot-caller attribution, idle/cold
exclusion and all ten streaming-reader controls pass. The compiler recording has
25,590 root Running samples, 25.590 seconds of sample weight and 27 ms unavailable
backtraces (0.1055%). Its target exits zero. Recording lifetime is 35.138 seconds;
it is not an ordinary throughput sample. Warm and profiled outputs are completely
byte-identical and the output passes the frontend control. Source, producer,
helper, revision and status guards close.

The existing call-site reader is authenticated separately and checked against
this fresh probe's actual disassembled BL instructions. ASLR normalisation and
the non-leaf return-PC-minus-one convention pass. Compiler call sites conserve
the original caller-edge weights exactly, and coverage/inclusive/self tables
are byte-identical to the primary reader. This adds attribution, not another
profiler recording or new test suite.

## Root CPU costs

Inclusive costs overlap and must not be added. Root CPU attribution excludes
external assembler/linker CPU; it does not predict wall-time gains.

| Operation | Root inclusive CPU |
| --- | ---: |
| Analyzer | 19.668% |
| Expression types | 14.658% |
| Local allocation wrapper | 9.324% |
| Tokenizer scanning | 8.527% |
| Stack-value forwarding | 7.546% |
| Instruction facts | 4.674% |
| Declared type lookup | 4.662% |
| Frame analysis | 3.994% |
| String Join | 2.536% |
| String Replace | 2.489% |
| Byte-copy helper | 2.380% |
| Class-name resolution | 0.246% |
| Local liveness | 0.141% |

Self CPU leaders are release (6.999%), string concatenation (6.440%), raw
allocation (6.389%), string release (5.533%) and raw free (5.092%). These do not
prove that ownership operations are redundant. Current class-name lookup is
small; the already accepted cache should not be extended merely because it was
previously hot. Earlier profile percentages have different inputs/denominators
and are not speed comparisons.

Exact sites identify 1.012% root CPU in pre-allocation epilogue-to-marker
replacement and 0.735% in compaction's epilogue-removal scan. Final replacements
cost another 0.383% and 0.356%; leaf replacement is 0.004%. The disabled-debug
statement append alone costs 0.895% inside string concatenation. Its helper
returns an empty string without touching state when debug information is off,
but the caller still allocates/copies the existing function string. Associated
ownership instructions are outside that one site's percentage; a wall-time
benefit is not established.

## Separate phase and memory diagnostic

No CPU sampler runs during this build. Existing process-tree accounting controls
pass, and the native observer independently captures a freed 64 MiB pulse,
excludes a 128 MiB child allocation, preserves exit status 23, passes twenty
mapped-region teardown cases and rejects malformed commands.

| Measurement | Observation |
| --- | ---: |
| Diagnostic wall/user/sys | 34.08 / 30.64 / 3.24 seconds |
| Kernel-maintained root resident peak | 851,279,872 bytes |
| Native sampled root peak | 850,591,744 bytes |
| Root maximum physical footprint | 843,826,088 bytes |
| `time -l` child-job peak | 851,279,872 bytes |
| Periodic `ps` root maximum | 780,648,448 bytes |
| Periodic `ps` process-tree maximum | 947,470,336 bytes |
| Periodic snapshots / native observations | 284 / 2,769 |

The root remains under the practical roughly 900 MB guardrail. The coarser
periodic observer misses a transient root peak: its maximum must not replace
the kernel value. Tree totals can double-count shared pages and are neither heap
use nor unique physical memory. Heap bytes and allocation counts remain
unavailable. This is one diagnostic, not a RAM reduction or performance cohort.
The image still matches the warm/profiled image exactly.

Exclusive phase tracing records 14.035 seconds direct emission, 6.506 seconds
assembly processing, 3.691 seconds reachability and 0.804 seconds validation.
No LLVM opt/llc work occurs in this warm native workload. The 33.058-second trace
span and 2.328-second remainder differ from wall time. Assembly processing is
about 19.1% of diagnostic wall time, supporting the already planned direct-object
pipeline as a larger future opportunity. The standalone architecture module must
still be implemented and tested before integration.

All 284 periodic roots match their raw PID/RSS rows and share one clock offset;
phase intervals are paired and sample assignment is conserved. Source loading
reaches roughly 453 MB, analysis 477 MB, reachability 639 MB, function emission
708 MB and assembly processing 781 MB in these snapshots. Those are process
samples, not attributed live allocations or proof that particular structures
can be released. The existing 1.55% assembly-piece lifetime experiment is not
repeated unchanged. Fixed producer entry frames are 7,216 bytes for
`buildDarwinArm64` and 2,464 bytes for `arm64EmitStatementSequence`; they are not
whole-programme stack peaks.

## Next action and retained evidence

The [next-step plan](next-step.md) selects a bounded allocation screen and keeps
larger instruction/layout and native-output work explicit. Future amd64 ideas
remain hypotheses with their own operand, ABI and unwind proofs.

Working storage remains below 3 GB. Inactive historical workload/symbol working
copies were retired only after authenticating complete archives, independently
extracting selected payloads by size/SHA/full stream and closing originals.
Superseded first/second current-feature images also normalise to the retained
accepted third. One optional old symbol image was left working because its early
archive omitted the local payload manifest; the initial retention attempt stopped
before any cleanup. Raw complete archives, current accepted producer and current/
immediate optimisation symbol producers remain. Restore retired paths before
historical guards or controllers are replayed.

Complete raw evidence archive SHA-256:
`20cdc962d76d5146a96ee127880b9c7935b26a654d8e1fded2cf4cf134ada0bc`.
All 589 payload files plus both manifests were independently extracted by
per-file size/SHA with full stream consumption and closing originals before two
completed caches and the byte-identical warm output copy were retired. Native
recordings, XML, controls, analyses, output and fresh symbol producer remain
working files; complete raw originals remain archived. Final working storage is
approximately 2.68 GB. Restore retired paths before historical replay.
