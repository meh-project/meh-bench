# Darwin ARM64 CRC experiments — 19 October 2026

No production CRC change was retained. Four-stream hardware CRC kernels reduced large standalone update time by about 66%, and v4 provisionally improved several large gzip decompression workloads by about 15–20%. However, small-input coroutine decoding consistently became slower. Separate balanced-order diagnostics confirmed losses against both serial controls for v5 and v6. The variants and unfavourable results are preserved here.

This is a source and evidence record, not a release. All work was private. The repository retained its original serial CRC implementations; the independently discovered coroutine migration repair was committed separately.

The three-role protocol also gives the shared baseline/control executable twice
as many launches as the candidate. Six-order balancing does not remove that
physical-executable frequency imbalance. Its contribution to the observed
differences remains unproven; see [the diagnostic limitation](LIMITATIONS.md).
The results below describe the recorded protocols, without establishing an
intrinsic small-input cost or a causal cache explanation.

## Read the results

- [datasets.tsv](datasets.tsv) inventories all 25 valid raw timing tables, their row counts, dimensions and SHA256 identities.
- [grammar-results.tsv](grammar-results.tsv) compares every integrated grammar extension and both balanced-order diagnostics.
- [large-workloads.tsv](large-workloads.tsv) gives the provisional v4 mixed/random medians, RSS, paired intervals and control drift for all four modes.
- [followup-selection.tsv](followup-selection.tsv) records all 30 cases selected from the 75-round confirmation, including positive unpaired medians. The remaining 29 cases were not run after grammar blocked acceptance.
- [INDEX.txt](INDEX.txt) lists the complete source/evidence tree. Detailed paths below are relative to the extracted bundle.
- [SHA256SUMS](SHA256SUMS) seals the published files, including the archive. Inside the archive, a separate `SHA256SUMS` seals the extracted text/source tree and `provenance.tsv` maps copied files to their original paths and hashes. Those originals were not cleaned up or modified by publication staging.

## Endpoint and method

The machine was an Apple M1 Max running macOS 26.7.1. PMULL support was verified. Standalone C++ builds used Homebrew LLVM clang 23.1.3, `-O2 -std=c++26`. The target scope is Darwin ARM64; other platforms were not changed or performance-qualified.

Integrated comparisons used the same pinned compiler for baseline and candidate:

`bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`

The compiler endpoint was committed as `6490210c`. Later integrated comparisons used the same migration-fixed runtime on both sides, represented by commit `770e5c25` and saved source manifests. Baseline and candidate libraries differed only in `crc32_native_darwin_arm64.s` and `crc32_update_darwin_arm64.s`. Builds used identical source/staged-library paths and flags, isolated caches, native NEON, `-O2`, full static runtime/stdlib and `--strip=never`. The source/compiler/program manifests and exact commands are retained.

Baseline and control execute the identical original serial program. Candidate executes the experimental CRC program. The four workloads are memory decoding, ordinary streaming decoding, coroutine streaming decoding with one worker, and compression. Input identities for all 22 files are preserved in `inputs.tsv`; copied input payloads are deliberately excluded.

Every integrated timing run checked saved source, compiler, input and program identities before and after. Memory output SHA256 was checked on every execution. Compression bytes had to match literally across variants and rounds, with system-gzip decoding checked during warmup. Stream/coroutine runs checked decoded count and successful trailer verification. Separate checks rejected damaged CRC trailers. Initial standalone experiments are exploratory: they retain source/build/correctness logs and raw data, but do not all have the later integrated build/program guard protocol.

Initial integrated measurements used two warmup rounds and three cyclic rotations of baseline/candidate/control. Paired intervals are 10,000-draw percentile bootstrap intervals on within-round percentage changes. These are per-comparison intervals, without a family-wide multiplicity adjustment. All original cyclic observations remain valid records of that protocol; the later order diagnostic is a separate experiment, not a replacement of unfavourable data.

The balanced diagnostic used six warmup rounds and 1,878 measured rounds, exactly 313 cycles of:

1. baseline, control, candidate
2. baseline, candidate, control
3. candidate, control, baseline
4. control, baseline, candidate
5. control, candidate, baseline
6. candidate, baseline, control

Each variant occupied each position 626 times. The schedule also balances all six directed predecessor pairs across round boundaries. The actual CSV order was audited. Both v5 and v6 timers finished before any reports ran. Paired reports retain the earlier round-based bootstrap; additional unpaired intervals independently resample the two median samples (10,000 draws).

## Kernels and rejected variants

The original serial loop, serial unrolls, scalar table-combination kernels, three-stream PMULL kernels, four-stream spans of 512/1,024/2,048 bytes, tiny dispatch variants, deferred dispatch, and the later integrated variants are all retained.

For the four-stream kernel, each 4,096-byte batch has four contiguous 1,024-byte lanes. The first lane starts with the raw seed; the other lanes start at zero. Adjacent pairs are combined with a 1,024-byte GF(2) advance, then the pairs with a 2,048-byte advance. The independently derived constants are `0xbbf2f6d6` and `0x7b4aa8b7`: `CRC64(0, CLMUL32(state, Kspan))` equals advancing that state through the indicated number of zero bytes. Solvers verify all 32 seed basis vectors; independent bitwise references validate actual data.

The kernels use caller-clobbered x0–x17 and v0/v1/v4/v5, leave platform x18 and callee-saved registers untouched, and allocate no heap or stack. Update returns a zero-extended raw CRC; null/zero returns the low 32 seed bits. One-shot starts from all ones and complements the result, returning zero for null/empty input. Negative-length handling belongs to the external Meh wrapper and was not redefined by these ASM experiments.

- **v4** uses deferred large-input dispatch, an exact first-word return, hardware word/halfword/byte tails and a special one-byte tail. The first word is discarded and the original pointer/state restarted for a full parallel batch, preserving batch divisibility. Its early raw dense matrix removed the earlier one-byte regression. It was not retained after integrated small-input losses.
- **v5** keeps the same parallel arithmetic and changes the serial loop to a bottom-tested word loop with one branch per word. Exact-word and tiny paths are retained. This did not fix the integrated grammar loss.
- **v6** retains v5's serial/entry instructions and moves the parallel bodies to `__TEXT,__text_crc`. A local hot trampoline uses supported direct branch relocations; there are no calls, extra exports or provider changes. This restored syscall/profile code to the original page but left stubs on the next page. It also failed the balanced grammar loss gate.

## Measured outcome

The v4 75-round confirmation contains 19,800 measured executions: 22 inputs × 75 rounds × three variants × four modes. Across 88 mode/input comparisons there were 41 gains against both controls, 20 inconclusive comparisons, 24 ambiguous positive paired estimates, one loss against both controls and two losses against one control. Including three additional positive unpaired medians produced the 30-case follow-up selection.

The large-workload gains were provisional, despite passing all output/identity guards. For example, v4 mixed/random streaming paired changes against baseline were −15.35% / −19.69%, and against control −14.58% / −19.31%. Memory results were approximately −15% / −20%; coroutine results approximately −14% / −18%. Compression improved by approximately 1–2% on the main mixed/random inputs. Full medians, intervals and RSS are in `large-workloads.tsv` and `evidence/v4-fixed-runtime/confirmed-summary.tsv`.

The acceptance blocker was coroutine decoding of Canterbury `grammar.lsp`, which performs exactly one raw update of 3,721 bytes and no parallel batch or one-shot call. The balanced diagnostic checked role order, while retaining the executable-frequency limitation above:

| Variant | Baseline / control / candidate medians | Paired vs baseline, 95% CI | Paired vs control, 95% CI |
|---|---:|---:|---:|
| v5 | 378 / 378 / 382 µs | +0.8152% [0.7895, 1.0811] | +1.0363% [0.7833, 1.0929] |
| v6 | 381 / 382 / 384 µs | +0.7712% [0.5168, 0.8197] | +0.5405% [0.2710, 0.8065] |

Unpaired intervals also exclude zero against both controls. The table of every protocol, including the original 75/375/1,875-round extensions and control drift, is `grammar-results.tsv`. Peak RSS changed by one 16 KiB page in opposite directions for v5 and v6, so lower RSS did not imply lower elapsed time.

A separate warmed raw-update matrix measured baseline/control/v5 medians of 439.330 / 440.366 / 438.516 ns at 3,721 bytes. Its intervals crossed zero against both controls. Thus hot serial CRC throughput did not explain a whole-program loss of several microseconds. The same raw matrix found approximately 66% time reductions at and above the 4,096-byte parallel threshold and no tiny-size positive point estimate above 2%. These isolated gains do not override the integrated loss.

## Layout and call audit

`evidence/scalar/call-trace/` preserves the call counts, exact instrumented sources and comparison of 13 sealed decoder/table/I/O bodies. Grammar has one update(3721); mixed input has 244 update(32768) calls and one update(4606). Traced baseline/candidate call counts matched.

`evidence/scalar/layout-audit/` preserves section/symbol/caller comparisons. In v5, text growth moved syscall/profile/stub code onto the next 16 KiB page; that baseline page originally held read-only data. Syscall has callers throughout allocation, stacks, I/O, time and condition support. In v6, syscall returned to the original page but stubs remained on the next page; `evidence/v6-cold-section/coroutine-layout.tsv` records exact addresses and sizes. Adding the cold section also adds a load command and shifts the text start by 80 bytes.

These observations support a general placement investigation, not a proven page-fault explanation. `os.Open` executes before the measured interval and can already touch syscall code. Six-order balancing reduced the earlier control-order concern but did not remove candidate losses. The precise cause remains unresolved; no further layout variant was retained.

## Correctness, failures and separate runtime discovery

The record retains exact correctness logs: 163,970 cases for serial/unroll controls; 279,390 for each three-stream harness; 852,098 for scalar harnesses; 182,030 for the four-stream raw variants; and 214,830 independent both-API cases for each integrated leaf algorithm/layout. Checks cover dense tiny lengths, alignments, random/high seed bits, split updates, threshold edges, large buffers, null/zero behaviour and protected-page boundaries. Full native/LLVM gzip differential and tar checks passed for the initial integrated kernel. Its wrapper selected the candidate library by default; suite-owned instrumented-library subtests retained their explicit library paths. Fixed-runtime v4/v5 each passed 180 actual gzip checks over all 22 inputs; v6's restricted two-app stage checked actual grammar and mixed streams plus the both-API reference and object/ABI checks.

Failures are retained and scoped rather than erased:

- An initial integration build accidentally auto-discovered the C++ reference harness beside the coroutine Meh fixture, causing duplicate main/unresolved test symbols. Moving the fixture into its own directory fixed the build before any integrated timings.
- An initial validation script used Ruby `filter_map`, unavailable in the installed Ruby. The corrected retry passed; both logs remain.
- Initial v6 cross-section conditional branches were rejected by the Mach-O assembler. A four-byte local trampoline and direct unconditional branch relocations fixed this before app builds or timings. Apple and LLVM assembly/export/register checks are preserved.
- The three-stream owner reported early prototype build/threshold faults corrected before every retained timing dataset. No failed/timed-out timer was used as a performance result. Timeout limits in scripts are bounds, not evidence of elapsed timeouts.
- An ABI probe initially failed in LLVM coroutine/default-arena runs. Original serial CRC and the older compiler reproduced it: it was an existing stack-migration argument/register corruption bug, not a PMULL ABI violation. The historical `evidence/scalar/ABI-FINDINGS.txt` is a point-in-time discovery note; its provisional language is superseded by the committed repair. An attempted arena size of 1,280 did not force that class: values below the 1,536 minimum were ignored, selecting the default 1,600-byte class.

The separate accepted migration repair and its full validation evidence are linked here instead of duplicated: [commit 770e5c25](https://github.com/Urethramancer/meh/commit/770e5c25), [migration evidence README](https://github.com/Urethramancer/meh/blob/770e5c25/bench/darwin-arm64/performance/results/migration-registers-2026-10-19/README.md). Post-repair CRC comparisons applied the same fixed runtime to both variants.

## Evidence scope and reproduction

The bundle contains source, scripts, raw and derived text tables, identities/guards, exact success/failure logs and layout audits. It excludes executables, objects, raw binary section dumps, build caches, copied corpus inputs and decoded/compressed output blobs. Unchanged library snapshots are represented by their complete saved manifests and committed endpoints; both changed CRC sources and workload fixtures are included. Original absolute paths in historical manifests are provenance, not paths that should exist inside the extracted bundle.

The global archive hashes verify the copied evidence. Historical run guards attest to their run-time endpoint; they must not be reinterpreted as a claim that today's repository or temporary originals still match those old manifests. The original programs were excluded deliberately, but their SHA256 identities and commands remain. Reproduction requires the recorded compiler/toolchain and source endpoint plus inputs matching the saved SHA256 values. Scripts are evidence of the exact commands, not permission to start a new timing run.

No result here authorises installing the rejected kernels. A future test against a genuinely changed accepted codec endpoint would be a new experiment with new identifiers, controls and loss checks.
