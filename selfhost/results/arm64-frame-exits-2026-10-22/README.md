# Resolve ARM64 frame exits once

The candidate emits the allocator's existing exit marker at optimised returns,
keeps it through allocation and frame compaction, then expands it once before
stack forwarding. Deferred-body returns use the same marker. This removes
scans that converted or removed already constructed epilogues. Debug, sanitiser
and disabled-machine paths retain their previous behaviour. Unknown instruction
text, frame-dependent fact invalidation and the 64-local/8,192-operation limits
remain intact. Emitted code is unchanged, so backend revision 22 is retained.

Seven alternating warm complete-compiler pairs compare matching builders with
their immediate predecessor, including the mutable-global fix. Original pairs
1–3 were preserved and 4–7 appended using the same warmed role caches and frozen
build/check function. Separate cold observations are not included below.

| Metric | Baseline | Candidate |
| --- | ---: | ---: |
| Median wall seconds | 33.70 | 33.29 |
| Median user seconds | 30.20 | 29.91 |
| Median system seconds | 3.33 | 3.11 |
| Median compiler peak RSS bytes | 851,378,176 | 851,410,944 |
| Generated compiler bytes | 8,957,360 | 8,957,360 |
| Symbol-bearing builder bytes | 9,731,632 | 9,731,632 |

Every warm pair favoured the candidate (0.18–2.11%); median paired saving is
1.46%. The role medians differ by 1.22%. This is a modest throughput improvement,
with effectively unchanged root peak memory. Normal static candidate size is
8,956,544 bytes, matching its predecessor; the full-runtime benchmark output
above is a distinct build policy. No installed compiler or root binary changed.

Acceptance checks pass:

- Three fresh static generations at one cache pathname reach a second/third
  normalised whole-image fixpoint; source/helper/producer identities close.
- Ten strict assembly comparisons cover allocation, compaction, deferred
  returns, cancellation, size, no optimisation, DWARF, ASan, TSan and Cortex-A76.
- Existing unit effects, emitted ABI/allocation/frame, direct/LLVM stack
  migration, guarded gzip and one/four-worker cancellation families pass.
  No permanent test runner or fixture was added.
- Both immediate predecessor and candidate freshly build and execute all 13
  frozen workloads. Complete normalised images and sizes match the accepted
  outputs for every workload. Original baseline-direct/LLVM identities are
  revalidated. No individual generated-code regression occurs. Original runtime
  measurements, including programme RSS, remain separately labelled historical
  data in `original-programme-runtime.tsv`; no new runtime gain is claimed.
- Separate observer runs pass source/tool/producer guards, output identities,
  fresh pulse/child/status/teardown controls and process-subtree accounting.
  Runtime dependency objects stay identical before/after each warm diagnostic.

The frozen workload library had been retired. Setup stopped before compilation;
its original Git snapshot was restored and every library file checked against
the archived inventory. Newer unrelated POOKA files were not substituted into
that fixed workload. The initial assembly setup also caught Bash's empty-array
nounset behaviour. Diagnostic setup caught an incorrect linker metadata path
and shell guards before starting any compiler. All failures and corrected
controllers are retained; completed observer calibration was revalidated and
reused, rather than rerun.

| Separate diagnostic | Baseline | Candidate |
| --- | ---: | ---: |
| Direct-emission phase seconds | 13.596 | 13.187 |
| Assembler seconds | 6.383 | 6.433 |
| Reachability seconds | 3.556 | 3.607 |
| Validation seconds | 0.777 | 0.793 |
| Root kernel peak RSS bytes | 851,394,560 | 851,410,944 |
| Root peak physical footprint bytes | 843,957,184 | 843,957,160 |
| Sampled process-tree maximum bytes | 933,412,864 | 943,095,808 |
| Builder section bytes | 8,728,546 | 8,731,983 |
| Generated compiler section bytes | 8,742,289 | 8,742,289 |
| `buildDarwinArm64` entry frame bytes | 7,216 | 7,200 |
| Statement-emitter entry frame bytes | 2,464 | 2,464 |

These two diagnostic runs are not benchmark samples. The sampled tree maximum
is 9.68 MB higher in the candidate observation; it can double-count shared pages
and varies with short-lived assembler/linker children. It does not establish a
memory benefit or an attributed regression. Root kernel peaks and seven warm
peak samples are effectively unchanged. PS misses the transient root peak in
both runs; native periodic sampling misses it in the baseline too. Kernel
peak accounting, not a periodic phase maximum, establishes the root high-water
mark. Heap sizes and allocation counts remain unavailable.

Section totals exclude PAGEZERO address reservation and LINKEDIT metadata.
Builder sections grow by 3,437 bytes (0.04%), within unchanged mapped segment
sizes and file padding. Generated compiler sections are identical. Entry frame
sizes are static function measurements, not maximum programme stack usage.
The small section cost is acceptable for the measured compilation saving;
there is no claim of a RAM reduction. Per-target phase/RSS tables conserve all
root samples and validate clocks and raw PS rows; they do not attribute heap
ownership or missed transient peaks.

The verified change is retained on main.
The source candidate is `9fa29eeb`, based on `33a839ab`. Raw screen, validation
and diagnostic evidence preserves patches, sources, producers, tools, flags,
all observations and independent restoration receipts. Completed caches and
restored library copies are retired only after extracted size/SHA checks and
closing original verification. Restore recorded original paths before replaying
old manifests. Original baseline and LLVM workload comparisons remain retained.

The next bounded step is a fresh calibrated CPU profile of this accepted source.
Use it to choose a larger remaining instruction-processing, type-query or
allocation target. Direct object emission remains a separately staged project:
implement and exhaustively validate the shared architecture module first.
Future amd64 should likewise retain compiler-owned frame exits symbolically
until layout is final, with its own return/unwind/effect proofs. No amd64
performance claim, floating-point change or public/runtime ABI change is made.

The final archive restoration completed successfully. Optional cleanup stopped
at an absent object-only cache after retiring the two archived diagnostic image
copies; comparison role caches remain working. See `diagnostic-retention.txt`.
