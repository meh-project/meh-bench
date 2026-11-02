# Fresh concatenation: deferred for programme RAM regression

Candidate `c26256b4` on `experiment/arm64-fresh-concat` consumes a syntactically
fresh left concatenation result with strAppend, preserving evaluation order and
manual-function fallback. **Not promoted:** compiler time and size improve, but
retained short-string RSS increases 31.1%. Main keeps ordinary concatenation and
ARM64 cache revision 23; candidate revision 24 remains experimental. No runtime,
public language or ABI change.

## Comparison

Baseline symbol producer: `8178c9c4adef274488329a319dc30f70a4a771481d58d0e2649177ad12bb0b43`.
Self-rebuilt candidate: `66211017e4afd9b5555c33820ac93f15ef0c6080ae3c7028e75d8b35f12d7513`.
Balanced generic/NEON, full-static benchmark output, one worker/shard, serial
alternating builds at controlled cache paths. Seven warm pairs include the
unchanged initial three; no negative pair is discarded.

| Seven-pair result | Baseline | Candidate |
| --- | ---: | ---: |
| Median wall seconds | 32.10 | 31.49 |
| Median user seconds | 28.54 | 28.09 |
| Median system seconds | 3.55 | 3.38 |
| Median job peak RSS bytes | 851,623,936 | 851,722,240 |
| Generated compiler bytes | 8,957,472 | 8,759,296 |

Median paired wall saving is **1.653%** (range −0.736% to 3.984%), user saving
1.400%. RSS is effectively unchanged (+96 KiB); output shrinks 198,176 bytes.
Separate cold observations are 43.49 / 42.73 seconds, RSS 900,431,872 / 896,008,192
bytes, excluded from warm statistics. See [seven-paired.tsv](seven-paired.tsv),
[seven-samples.tsv](seven-samples.tsv) and [seven-summary.log](seven-summary.log).

## Programme memory determines the decision

Both producers verify every retained value and zero leaks. Allocation telemetry
is separate from alternating RSS observations.

| Retained diagnostic | Baseline capacity bytes | Candidate capacity bytes | Baseline / candidate peak RSS bytes | Pairs |
| --- | ---: | ---: | ---: | ---: |
| 32 × 1 MiB, empty inner append | 33,554,496 | 67,108,928 | 38,895,616 / 38,912,000 | 7 |
| 8,192 × 64-byte payload, empty inner append | 540,672 | 1,064,960 | 3,358,720 / 4,423,680 | 7 |
| 8,192 × 64-byte payload, non-empty inner append | 548,864 | 1,081,344 | 3,375,104 / 4,423,680 | 15 |

Every small-probe pair repeats its role's RSS. Non-empty `(value + ":") + "!"`
adds **1,048,576 resident bytes (31.1%)**: doubled capacity moves results from
128-byte to 256-byte allocator classes including headers. Large demand-paged
buffers conceal spare capacity in RSS; capacity and resident memory differ.
The large probe saves 32 allocation/free calls without reducing map calls.

The initial 131,072-result leak-instrumented pilot failed under a 30-second cap;
its underlying exit status was not retained, so a timeout is not proven. It has
no valid paired result. The bounded 8,192-result retry completes with zero leaks.
Definitions and all observations remain under `capacity*` and the raw archives.

## Correctness, workloads and resources

- Existing operator/operand lifetime and accumulator fixtures pass for baseline,
  first candidate and self-rebuilt candidate under direct/LLVM: 18 images. New
  parameter rows cover association/empty operands, side-effect order and RHS owner
  replacement. No new permanent runner. Assembly has 12 concatenations originally
  versus seven concatenations/five appends; manual lowering retains all 12.
- Three fresh static generations at one active cache pathname reach the normalised
  second/third fixpoint. Third SHA-256:
  `6eed7c62b8f1f1b6a0c11d450361538b37814e8009bd44b4fc10b18d0167c043`.
  Allocation/frame, constructor, stack migration, guarded gzip, cancellation,
  ownership and none/debug/size/ASan/UBSan/TSan/A76 policy controls pass.
- Both producers rebuild all 13 authenticated frozen workloads with exact semantic
  controls. Twelve images match; `syntax_tool` changes with unchanged file size.
  Fifteen rotating predecessor/candidate/LLVM samples show an unresolved 0.281%
  paired syntax saving; report neutral. All three batch RSS medians are 2,310,144
  bytes. [Workload identities](workloads/candidate-identities.tsv),
  [original runtime results](original-programme-runtime.tsv) and `syntax-runtime/`
  retain individual outcomes; identical images reuse authenticated controls.
- Separate calibrated compiler kernel peaks are 851,640,320 / 851,738,624 bytes;
  physical footprints 844,153,768 / 844,317,608 bytes. Sampled tree peaks differ
  but establish no saving. Loaded sections shrink 200,064 bytes. arm64ExprValue's
  entry frame grows 3,392 → 3,408 bytes; the new helper has a 256-byte frame.
  Entry frames are not peak stack; heap-byte attribution remains unavailable.
  See [resources.tsv](resources.tsv), [affected-frames.tsv](affected-frames.tsv)
  and `programme-memory/` for separate programme observations.

## Reproduction and lesson

Use the [shared verification procedures](../../../../meh-docs/test-inventory.md).
`definitions/` preserves original controllers/fixtures; `source-definitions.tsv`,
`measurements.sha256`, resource/self-host identities and SHA256SUMS authenticate
text and externally stored raw evidence. The shared
[archive inventory](../raw-archives.tsv) records payload hashes. Verification
receipts precede retirement of completed caches/duplicate images; restore recorded
paths before historical replay. Failed setup/archival attempts remain in raw
archives, rather than being repeated in the current procedure.

For future amd64, test allocator size classes and retained small/non-empty results
before adopting fresh-chain consumption. Fewer allocations and smaller generated
code do not imply lower programme RAM. LLVM already has analogous chain lowering;
this experiment does not justify an unconditional direct-backend optimisation.
