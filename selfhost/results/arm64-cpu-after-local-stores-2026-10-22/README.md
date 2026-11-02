# Accepted CPU profile after stable owning-local stores

Accepted source `0b739604`, captured at clean main `a4d79976`. Normal-policy
symbol-preserving producer: runtime auto, O2/balanced, generic/neon, static
libraries, one worker/shard, 9,634,048 bytes; SHA-256
`b2abe858965bcc75a72a53d6e9f70e345ad96553a08a89c424e304d48107a6c6`.
The workload builds the compiler with full static runtime/stdlib and warmed
dependency caches. Producer and workload policies remain distinct. Installed and
root compiler binaries are untouched; builds, profiling and tests are serial.

Time Profiler 27.1, Apple M1 Max / Mac Studio, 32 GB. Root PID 42071, recording
lifetime 36.618349 seconds. **26,340 Running samples / 26.340 seconds CPU weight**,
including 45 ms of unavailable backtraces (0.171%). Child assembler/linker CPU is
excluded. Inclusive values overlap and are not predicted savings. The accepted
[6.22% paired throughput result](../arm64-local-list-stores-2026-10-22/README.md)
remains the timing evidence; profile-to-profile differences do not replace it.

| Inclusive root CPU | Percentage |
| --- | ---: |
| Expression typing | 16.28% |
| Lexing | 9.53% |
| Decoded local allocation | 8.51% |
| Stack-value forwarding | 7.07% |
| Class descriptor lookup | 4.43% |
| Function instruction lookup/decoding | 4.32% |
| Declared-type lookup | 4.22% |
| Frame analysis | 3.80% |
| Function line splitting/reuse | 3.76% |
| String joining | 2.48% |
| String-copy helper, self | 2.37% |
| Backend epilogue replacement | 2.33% |

See [inclusive](top-inclusive.tsv), [self](top-self.tsv),
[caller edges](callers.tsv) and [coverage](coverage.tsv). The store helpers each
have one sampled millisecond (0.0038%), so their eligibility checks are not an
observed large new cost. The byte-copy helper's reduced share is consistent with
the accepted loop change; it does not establish an independent speed percentage.

## Next bounded candidate

Class lookup spends **1.56% of root CPU in map iteration**, predominantly under
function-field queries. `arm64ClassInfo` first tries an exact name, then scans the
struct registry for a qualified suffix and returns its first matching descriptor.
The registry is populated once near backend startup. Its interface registry has
different mutation behaviour and must not share an unqualified resolution cache.

Audit a bounded, compilation-local cache of class-name fallback results, enabled
only after the struct registry is complete. Preserve exact-name precedence,
original ambiguous-suffix winner, misses and descriptor identity. Do not cache
mutable `SType` results or change declared-type/interface resolution. This is a
private name-to-existing-metadata memo, not an ownership-effect summary. Require
an independent old/new oracle, mutation-disabled-cache controls, capacity fallback,
strict programme/output identity and measured costs before retaining it.
See the [candidate plan](next-step.md).

Instruction processing remains an alternate lead: 4.32% instruction lookup and
3.76% line handling. Existing text/frame invalidation and the 8,192-operation /
64-local allocator limits remain essential. Epilogue replacement now costs only
2.33% inclusive, so its potential is smaller than in the preceding profile. Do
not assume deeper graph colouring is the expensive part of allocation.

## Memory and controls

Separate accepted resource runs remain approximately **890.7 MB fresh / 841.7 MB
warm kernel root RSS**. Loaded sections, programme RSS, fixed frames, physical
footprint and sampled process-tree values remain separate in the accepted store
report. No meaningful whole-compiler RAM saving is established. Phase samples
locate growth in source/analysis structures and assembly intermediates but do not
prove removable live heap; heap allocation bytes/counts remain unavailable.

Reader/probe/control/record/archive sources authenticate against primary archive
`54cd8fb57b24fa475299a6ed7bf5a14b67cbb7ee09f6fdb317fbbcd0fc81161f`.
Reader, probe and controls are unchanged; only producer/output paths and two
caller-selection names change. Fresh checksum/hot/caller/idle controls and ten
reader controls pass. Warm/profile output images are byte-identical, SHA-256
`10899e5438b764b693f93b27b69c65c22ebf5d0b348cc530ce25c0ed08082b92`.
Frontend and source/tool/producer/revision/status closing guards pass. The reader
uses 19.58 seconds / 85,688,320-byte RSS, separately from compiler resources.

Primary evidence archive:
`09d02dc490aaf0d960575b20f941d6cb2158e630d92a94c432e1501fc4d59051`.
All 424 payload files and both manifests are independently extracted and checked
per-size/SHA, with full consumption and closing originals, before retiring only
the completed dependency cache and identical warm output. Native recordings,
XML, analyses, controls and useful producer remain. Thirty-nine earlier derived
disassembly exports were independently re-extracted from their programme archive
before working-copy retirement; [restoration metadata](retired-disassembly-exports.tsv)
is retained. Executables and raw measurements remain. The run starts with 350 MB
reserve and stays below the strict 3 GB work-folder limit. Local retention is not
an off-host backup.

After one more optimisation candidate is verified or disqualified, switch to the
requested `mld` installation/package and minimal Ennui POOKA/ENCL diversion. No
ABI or memory-handling work is part of that diversion. Future amd64 can reuse a
stable registry lookup cache after its own registry-lifetime and name-resolution
audit; no amd64 performance claim is made.
