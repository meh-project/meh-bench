# Fresh CPU profile after frame-exit optimisation

Profile main `302be607`, using the unstripped, static, normal-runtime, balanced,
generic/neon producer whose complete source content matches the accepted
candidate. Compiler SHA-256:
`757dff6b7a1d7efc39ab2d22fa93e63d0df63d1209bace90786303d6d2d3ef51`.
The workload is a full-runtime static compiler build with one worker and LLVM
shard, its own warmed dependency cache and a fixed output pathname.

The native recurrence probe passes independent checksum, expected hot A/B
weights and caller chains, idle/cold exclusion and ten malformed/reference/PID
reader controls. Root compiler coverage is 25,401 Running samples / 25.401 s
weight; unavailable backtraces account for 27 ms (0.106%). Warm and profiled
outputs match byte for byte; frontend, source/tool/producer and revision/status
guards close. CPU profiles remain separate from the phase/kernel/tree runs in
the [accepted change](../arm64-frame-exits-2026-10-22/README.md).

| Remaining inclusive CPU cost | Root sample weight |
| --- | ---: |
| Analyser | 20.04% |
| Expression type queries | 14.84% |
| Local allocation wrapper | 9.35% |
| Tokeniser | 8.43% |
| Stack-value forwarding | 7.60% |
| Declared-type resolution | 4.89% |
| Function instruction facts | 4.79% |
| Frame-size analysis | 3.70% |
| Scanner byte matching | 3.59% |
| Variable cloning | 2.66% |
| Class-field indexing | 2.20% |

Inclusive weights overlap and are not predicted savings. Final epilogue
`Replace` calls now account for 1.07% root weight; the earlier profile assigned
2.49% to all five replacement sites. This is consistent with removed work,
not a second throughput measurement. Self samples still highlight retain,
release, allocation/free, string concatenation and map iteration. No heap or
allocation-count measurement is supplied by this CPU record.

Declared-type resolution is the next bounded lead. It repeatedly walks named
interface, struct and class registries, even for names eventually resolved by
the primitive fallback. Map iteration beneath it alone accounts for 1.53% root
weight. Preserve lookup order and fresh mutable type results while avoiding
repeated registry searches; see `next-step.md`.

Scope cloning has another concrete allocation lead: `VarInfo.init` creates four
empty coroutine lists, and `cloneVariable` immediately replaces each with a new
empty list before copying values. Preserve this as a later small experiment;
its 2.66% inclusive cost is an upper bound, and all list construction across the
compiler accounts for only 1.04% root weight. Avoid promising a large gain.
Scanner matching and ordered instruction facts remain alternatives. Do not
repeat rejected field-widening, string REV or MADD experiments unchanged.

Existing memory-stat telemetry exposes operation counters, not live heap bytes.
Validate its availability and meaning in this producer before using it to
quantify allocations. Root kernel/physical/periodic/tree memory and programme
RSS remain distinct from those counters and from static section/stack sizes.

The full raw archive passed independent extraction with size/SHA checks,
complete inventory and closing originals (441 files). It includes both retained
comparison caches as they existed after the diagnostics, avoiding assumptions
about incidental cache metadata. Only those two caches, the completed fresh
profile dependency cache and its byte-identical warm-output copy were retired.
Raw recordings, XML, current producer and output remain working. Restore listed
original paths before replaying old manifests. No permanent tests were added.

Future amd64 should share immutable lookup answers and instruction facts while
constructing fresh mutable type wrappers and invalidating at registry changes.
This is compiler bookkeeping; target-specific operand/ABI proofs remain
separate. No amd64 performance claim is made.
