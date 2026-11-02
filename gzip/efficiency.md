# Gzip efficiency on Darwin/arm64

The [literal-append compiler results](results/literal-append-2026-10-19/README.md)
remove redundant reference-count calls around integer-literal appends whose
local owner remains alive. With the single-initialisation library held fixed,
compression takes a further 1.0–37.5% less time across all 22 inputs: 1.6% on
mixed input, 31.2% on fields.c and 23.4% on cp.html. All 21 selected longer
follow-ups finish without a confirmed aggregate decoder loss; small decoder
differences and two positive secondary paired intervals remain inconclusive.
Compression/streaming RSS stays unchanged and memory-decoding RSS rises 16 KiB.
The record retains all 64,848 measured calls, role calibrations, ownership
proofs, native/LLVM checks and the compiler fixpoint.

The [compression scratch results](results/scratch-init-2026-10-19/README.md)
remove three explicit initialisation calls already performed by constructors.
All 22 inputs improve under both interval estimates: compression takes
1.7–36.2% less time, including 2.3% on mixed input, 32.1% on fields.c and
26.1% on cp.html. Process RSS falls 16–32 KiB, compressed bytes stay identical,
and decoder executable pairs remain byte-identical. The record retains all
7,392 measured calls, role calibrations, profiles and native/LLVM checks.

The [lazy fixed-table results](results/lazy-fixed-2026-10-19/README.md) defer
streaming Huffman setup until the first fixed block. All 22 ordinary and joined
streaming inputs have negative paired intervals, with no positive primary or
cross-role point estimate. Mixed-input ordinary streaming takes 2.0% less time
and joined streaming 1.4% less; grammar improves 31.3% and 28.3%. Process RSS
stays unchanged or falls 16–32 KiB. The record preserves five overlap-affected
original cohorts separately from their successful quiet repeats, all 16,464
measured calls, byte-identical memory/compression controls and correctness checks.

The [single-initialisation results](results/single-init-2026-10-19/README.md)
remove duplicate table and window setup for each streaming gzip member.
Controlled builds and 84 four-role rounds on all 22 inputs find no positive
primary or cross-role point estimate. Mixed-input ordinary streaming takes
2.1% less time and joined-task streaming 1.6% less; the tiny grammar input
improves 25.3% and 22.9%. Process RSS falls 32–48 KiB. The memory and compression
fixture pairs are byte-identical, and native/LLVM exact-output, gzip/tar and
differential checks pass. The record preserves earlier HOLD measurements,
the metadata audit, all 14,784 controlled samples and role calibrations.

A subsequent [variable-offset compiler candidate](results/variable-offsets-2026-10-19/README.md)
is rejected. Longer follow-ups confirm small compression losses, and fresh
same-input Go/zlib checks fail the competitor exception on the affected inputs.
The record retains the full confirmation, all 16 follow-ups and comparator
measurements. Its instruction-count savings are not a retained compiler gain.

The [constant-offset compiler results](results/raw-offsets-2026-10-19/README.md)
fold aligned literal offsets into native raw loads and stores. With identical
codec sources, complete mixed-input memory decoding takes 3.1% less time,
ordinary streaming 18.2% less and joined-task streaming 20.7% less. All 22
inputs receive 75 rounds in four modes; 11 ambiguous cases receive 375 rounds.
No repeatable slowdown is found. Decoded and compressed bytes remain identical;
native/LLVM differential, tar, raw-access and coroutine checks pass. Memory RSS
medians rise 16 KiB, streaming/compression fall 16 KiB, and coroutine changes
range from zero to +16 KiB. These process observations establish no general
heap saving. The record retains all 32,175 main and extended timed samples,
alongside the separate pilot, code-size evidence and compiler fixpoint.

CRC validation also exposed an existing
[stack-migration register bug](../darwin-arm64/performance/results/migration-registers-2026-10-19/README.md).
The repair keeps saved registers inside the copied stack region on ARM64 and
x86-64. Original/fixed native and Rosetta proofs, all five operating-system
assembly audits, and native/LLVM coroutine checks are retained. This phase
claims a correctness repair; CRC measurements use it in both variants.

The [parallel CRC experiments](results/crc-parallel-2026-10-19/README.md)
reduce warmed large-buffer kernel time by about 66%, with provisional large
gzip gains of roughly 15–20%. No kernel is retained: a small coroutine input
still loses against both controls in the six-order diagnostic. The record
preserves 84,222 measured rows, rejected variants, output guards and layout
audits. Physical executable reuse remains an unresolved control limitation;
the observed differences establish no causal cache explanation or release gain.

The separate [four-role calibration](results/four-role-calibration-2026-10-19/README.md)
balances executable frequency and role order across 12,528 measured runs.
It does not confirm losses, but does not establish equivalence or justify
retaining a CRC change. These original metadata-confounded endpoints and the
later neutral builds are separate evidence; no causal cache mechanism is identified.

The [direct four-change comparison](results/streak-2026-10-19/README.md) measures
`d8b4fecc` against `43671991` with 75 paired rounds on eight complete inputs.
Mixed/text memory decoding takes 21.2%/28.2% less time; ordinary streaming
takes 10.7%/15.3% less, and joined-task streaming 16.4%/21.9% less. These are
direct endpoint measurements, not products of earlier percentages. Random
memory and ordinary streaming remain ambiguous; coroutine random improves
about 2% against both controls. Memory RSS medians rise 16 KiB, ordinary
streaming stays unchanged and coroutine medians stay unchanged or fall.
The record retains all 5,400 samples, output checks and source/build guards.

The subsequent [streaming profiles](results/decode-profile-2026-10-19/README.md)
find native CRC work in 18–24% of samples. Private 16-byte and 64-byte CRC
loops pass independent reference and guard-page checks but give no useful
large-buffer gain and increase tiny-call costs, so neither is retained.
Stored-copy disassembly identifies repeated raw-access stack traffic as a
separate compiler target. This diagnostic phase claims no application gain.

## Last full compression comparison with Go and zlib

The [shared-load results](results/hash-load-2026-10-18/README.md)
compare the earlier shared-load endpoint against Go 1.27.2's default and
zlib 1.2.12 level 6, before the later optimisations recorded above.
That Meh endpoint takes 26.30% less time than zlib on mixed input (43.248 versus
58.682 ms) and is 4.40x faster on random input. Go remains faster on all
22 inputs, including 4.95x on mixed input and 5.05x on repeated text.
Meh produces smaller output than Go on 20 of 22 inputs. Process RSS includes
runtime and input/output buffering; the complete tables retain all values.
The [preceding compiler-only comparison](../darwin-arm64/performance/results/scalar-helpers-2026-10-18/README.md)
and [Go source investigation](results/competition-2026-10-18/README.md)
retain the earlier measurements and further optimisation targets.

Acceptance rule: a retained change with a confirmed slowdown on an input must
still outperform Go or zlib on that same compression workload.

The later [native buffer ownership repair](../darwin-arm64/performance/results/buffer-ownership-2026-10-19/README.md)
fixes leaked frozen results and temporary append arguments. A checked batch of
256 compressions of 64 KiB prefixes uses 54–85% less peak process memory.
Canonical compression checks find no repeatable speed loss; no new speed gain
is claimed. Single-operation RSS rises 16 KiB, and batch timings remain noisy.

## Memory decompression copies

The subsequent [table-pointer results](results/lookup-pointers-2026-10-18/README.md)
reuse the four private RFC table item pointers after symbol validation. This
removes repeated reference-count and bounds-check calls. Seventy-five paired
runs on all 22 inputs save another 6.7% on mixed input, 9.1% on repeated text
and 11.8–15.7% on source and spreadsheet inputs. Ambiguous cases receive
375 runs; no repeatable loss is found, including compression controls.
Memory and joined-task peak RSS medians rise 16 KiB; the decoder frame grows
112 bytes and adds no heap buffer. Output remains identical. Native and LLVM
full differential and streaming/tar suites pass. The compiler is unchanged.

The [memory-copy results](results/memory-copy-2026-10-18/README.md) extract
match copying into a small helper with independent native register allocation,
construct short repeating words directly and seed wider copies for periods
three, five, six and seven. The compiler is unchanged. Seventy-five paired
runs on 22 inputs find 14.7% less time on mixed input, 20.2% on repeated text
and 31.2–75.6% on periodic inputs. Ambiguous cases receive 375 runs; no
repeatable loss is found, including separate ordinary compression checks.
Decoded and compressed output remain identical; measured peak RSS does not
increase. Native, LLVM and coroutine guarded-copy tests pass.

The complete 15-run competitor comparison measures memory decode at 4.597 ms
for Meh, 3.992 ms for Go and 2.212 ms for zlib on the 7,999,998-byte mixed
sample. That 15.2% gap to Go applies to this input and run; other inputs have
larger gaps. The record also retains the earlier comparison that measured
a 23.0% gap. These timings cover complete in-memory decoding and checksum
verification, with file loading and output writing outside the interval.

## Streaming decompression copies

The latest [streaming table results](results/stream-lookups-2026-10-19/README.md)
read validated RFC entries directly and reuse their extra-bit counts. They
save 8.0% on mixed streaming and 9.9% on repeated text; joined-task savings
are 6.4% and 9.2%. All 22 inputs receive 75 runs, ambiguous cases 375, and
coroutine random data 1,875. Random's tiny effects remain control-dependent;
no repeatable loss against both controls is found. Ordinary RSS is unchanged
and coroutine medians fall 16 KiB, with no new heap allocation. Native/LLVM
core differential and tar checks, boundary models and exact coroutine output
checks pass. The record includes fresh 75-run random-input Go/zlib comparisons.

The subsequent [numeric-copy results](results/stream-short-copy-2026-10-18/README.md)
call numeric match and stored-copy kernels directly from the reader and copy
short repeating matches by words. Seventy-five paired runs on all 22 inputs
find improvements against both baseline controls: 4.4% on mixed input, 5.9%
on repeated text, 0.6% on random input and 66.6–70.4% on periodic inputs.
Joined-task streaming improves 11.0% on mixed input and 14.4% on repeated text.
Ordinary RSS medians rise 16 KiB; coroutine changes range from -16 to +16 KiB.
No heap buffer is added, and input/output/history buffers remain 32 KiB each.
The record retains rejected variants and their 375-run regression checks.
Native/LLVM differential and streaming/tar suites, three guarded-copy modes,
reader/emitter models and exact coroutine output checks pass. Compiler,
runtime, memory decoder and compression controls are unchanged.

The subsequent [stream-interface investigation](results/stream-interfaces-2026-10-18/README.md)
measures full-file streaming before the numeric-copy change at 5.743 ms for Meh, 2.030 ms for Go and
0.928 ms for zlib on mixed input. Separate 75-run diagnostics measure 5.671 ms
from a file and 5.558 ms from preloaded memory, with only 84 source reads.
Compressed-file copying alone takes 0.148 ms. Direct reads and larger output
buffers give no useful gain. Random input benefits more from preloading;
text and source remain dominated by incremental decoding. The record retains
all 22-input competitor results and four-input interface diagnostics, without
changing stream behaviour or claiming a general conclusion about other readers.

The [streaming-copy results](results/stream-copy-2026-10-18/README.md)
profile both decoders and reduce address calculation and history-cursor
updates in streaming match copies. Match and stored-block paths use eight
explicit word copies per 64 bytes, preserving overlap order and bounded tails.
This changes the gzip library, with the compiler and memory decoder unchanged.
The record includes all intermediate trials, 75-run comparisons on 22 inputs,
375-run checks on ambiguous results and exact decoded-output verification.
The final checkout build takes 10.0% less time on mixed input, 12.5% on
random input and 16.9–21.5% on periodic inputs, with no repeatable loss found.
Peak RSS medians are unchanged; each copy helper uses 96 extra stack bytes.
Native and LLVM differential and streaming/tar suites pass.
See [inlining and inspection](../../meh/docs/darwin-arm64-backend.md#inlining-and-inspection) for current guidance.

## Constant-shift compiler trial

The [immediate-shift trial](../darwin-arm64/performance/results/immediate-shifts-2026-10-18/README.md)
is not retained. Seventy-five repeats find roughly 2% gains on long-match
inputs, with repeatable small losses on several other inputs. A private
numerical coroutine kernel improves 22.6–23.1%, but that does not satisfy the
requirement to preserve gzip performance elsewhere. Correctness and native
self-hosting checks pass; the production compiler is restored.

## Reuse input words across hashes

The insertion loop derives both hashes from one eight-byte input load. Hash
helpers accept loaded values, and local arguments let the existing automatic
inliner expand them. This is a codec-source change. Seventy-five rotating
repeats on all 22 inputs measure 2.04% less time on mixed input, 2.57% on
repeated text, 1.08% on compiler source and 1.55–2.49% on periodic inputs.
No repeatable slowdown is found. Three small-input p95 increases do not repeat
with 375 runs and identical-file controls. Compressed bytes are unchanged;
native/LLVM differential and guarded-state tests and streaming/tar checks pass.
The bulk insertion frame shrinks by 80 bytes and instruction size grows by
four bytes. A page-sized RSS difference varies between builds; no general
heap-workspace saving is claimed. The linked record retains all intermediate
variants, raw samples and current competition.

## Prefix-gated batched comparisons

The [batched-register experiment](results/neon-batch-2026-10-18/README.md)
tests 8- and 16-byte match-prefix gates before four parallel NEON comparisons.
The 8-byte gate reduces full 258-byte kernel time by 18.6% against scalar C,
but 75-repeat codec comparisons still favour scalar C on mixed, repeated-text
and periodic inputs. The repeated-text candidate also loses to both Go and
zlib. Production is unchanged. Separate match-length counts show that 83.3%
of source matches end before 16 bytes; repeated text has almost exclusively
long matches, but too few calls for a large projected total saving. The record
includes guarded correctness, exact-output checks and all raw observations.

## Unconditional address-hoisting trial

The [scalar address-hoisting pilot](results/match-bases-2026-10-18/README.md)
is not retained. Fifteen pairs suggest roughly 1% gains on large matched
inputs, with losses on several smaller inputs. The user requested skipping
that tradeoff; the longer comparison was stopped and all partial observations
are retained explicitly. Both source variants pass native/LLVM guarded matcher
checks. Production sources are restored. Further work should test a cheap
match-level prefix gate before adding an input classifier or adaptive policy.

## Bounded 128-bit NEON matcher trial

The [private NEON trial](results/neon128-2026-10-18/README.md) compares the
production matcher with scalar C and two 128-bit C versions. Guarded bounds
and 10,341 reference cases pass. Fifteen-repeat focused kernels find 29.4%
less time for a full sixteen-byte match and 7.7% for a full 258-byte match
with the unrolled variant. Direct vector loads and one compact result transfer
per comparison keep register movement bounded.

Seventy-five four-way repeats on all 22 gzip inputs show a tradeoff. The
unrolled NEON version takes 1.34% more time than scalar C on mixed input and
1.57% more on repeated text, while compiler source improves by 0.36%.
Identical-file controls span zero, and both NEON variants have one extra
16 KiB process RSS page. Production keeps the portable Meh matcher. The
scalar C control itself improves large matched-input medians by 3–4%, pointing
to further address/tail and code-generation work independently of SIMD width.
The linked record preserves all variants, raw samples, kernels and disassembly.

## Batched hash-table insertion inside matches

This direct DEFLATE change replaces an insertion call for every interior byte
of an accepted match with one range loop, hoisting block-tail checks. Hashes
and table updates retain their exact order, preserving compressed bytes.
Seventy-five alternating pairs measure 20.46% less time on mixed input,
23.27% on repeated text, 23.48–24.28% on short-period inputs and 4.19% on
compiler source. The instruction section grows by 648 bytes (0.31%); working
buffers are unchanged. A 375-pair check does not reproduce the initial 1%
slowdown on `xargs.1`; no speed gain is claimed there or on random input.
Native/LLVM table-state and guarded-tail regressions, the full gzip
differential suite and streaming/tar checks pass. The linked record includes
all cohorts, controls and current competition.

## Automatic scalar helper inlining

This compiler-only phase broadens automatic inlining to small multi-statement
helpers, short branches, unsigned arithmetic and byte/word loads. Constant
arguments expose existing simplifications. Bounds on expansion, caller frames
and scratch requirements control code growth; no directive is needed.
Seventy-five alternating pairs measure 19.45% less compression time on mixed
input, 21.55% on repeated text and 21.47–21.73% on short-period inputs.
Compressed bytes and codec source remain unchanged, and median RSS matches
on all 22 inputs. The gzip instruction section grows by 272 bytes (0.13%).
Two small-input gains are confirmed with 375 pairs and identical-file controls.
The linked record includes raw timings, current competition, self-hosting and
native/LLVM regression evidence.

A separate [larger-block trial](results/block-size-2026-10-18/README.md)
can match zlib's compression ratio on repetitive inputs, but substantially
regresses mixed-input speed and memory. The unconditional change is rejected;
production block policy remains unchanged.

## Unrolled comparisons for overlapping matches

The [overlapping-match follow-up](results/overlap-unroll-2026-10-18/README.md)
extends the existing bounded 64-byte unroll to distances below eight. Two
51-pair checks and a 255-pair check establish a small gain on four short-period
inputs: final medians improve by 0.85–1.23%, with identical compressed bytes.
The extended check covers all eighteen other internal/corpus inputs as well;
median changes range from -0.47% to +0.14%. Identical-file controls differ by
at most 0.04%. The spreadsheet's small slowdown and one extra 16 KiB process
RSS page are recorded explicitly; no codec buffer or allocation changes.
The separate four-byte token-flush experiment is not retained.

## Bounded word comparisons for match tails

The [match-tail optimisation](results/match-word-tail-2026-10-18/README.md)
compares full eight-byte words before the existing byte tail, including
overlapping input ranges. Fifty-one alternating native pairs show 20.7–20.9%
faster compression on four short-period synthetic inputs and 4.6% on the
Canterbury fax bitmap. The other corpus/internal timings are mostly flat;
compressed bytes remain identical. Median process RSS is one 16 KiB page
lower in these cohorts, without any working-buffer allocation change.
Native and LLVM pass the 10,341-case guarded matcher regression and the full
gzip differential, sampler, Huffman, guarded-tail, tar and streaming suites.

## Direct traversal of match-sampling windows

The [sampling-window optimisation](results/quick-match-2026-10-18/README.md)
skips the gaps between the existing three sampling windows, preserving exact
positions, hash-table state and compression decisions. Fifteen alternating
native pairs measure 27.9% faster compression on the 8 MB deterministic random
input and 5.7% on mixed text/random/text. Other medians remain within -0.6%
to +1.3% across sixteen inputs; median peak RSS is unchanged on all eighteen.
Compressed bytes match exactly, independent decoding passes, and native/LLVM
reference, differential, guarded-tail, tar and streaming checks pass. A longer
source-input check does not reproduce an initial worst-sample slowdown. The
record retains both cohorts and makes no memory-saving or general codec claim.

## 18 October 2026 baseline and encoding correction

Measured current standard-library sources with the verified native compiler
from commit `b30ee6054c8c3ef43eb5864f09fb22271c680493`, `-O2`, full static
runtime and static standard library. The compiler binary SHA-256 was
`e4a6f478872bb0957932f6629c61fca511e3405e85590cb28a77ee98dd3cac2c`.
The separate, uncommitted register-carrier experiment was excluded.
References: Apple clang 21.0.0 with system zlib **1.2.12**, and Go **1.27.2**.
zlib used level 6; Go used its default; Meh has its own fixed policy rather
than interchangeable compression levels.

Seven rotating interleaved samples followed two warmups per implementation,
workload and corpus. Timers covered the existing comparison fixtures' codec
operations, excluding file loading and output writes. Streaming decode
included source reads and copying to discard. All decoders received the same
Go-produced reference stream. Profiling ran separately from ordinary timings.

| Input | Bytes | Compress ms, Meh / zlib / Go | Gzip bytes, Meh / zlib / Go | Inflate-memory ms, Meh / zlib / Go |
| --- | ---: | --- | --- | --- |
| Text/random/text | 7,999,998 | 72.753 / 58.741 / 8.709 | 2,702,710 / 2,690,088 / 2,690,097 | 7.683 / 2.303 / 4.276 |
| Repeated text | 8,000,000 | 93.746 / 18.665 / 10.680 | 52,801 / 31,231 / 31,494 | 7.601 / 2.191 / 3.762 |
| Compiler source snapshot | 1,262,514 | 66.446 / 29.530 / 9.829 | 284,411 / 275,040 / 286,697 | 20.947 / 1.528 / 4.986 |
| Deterministic random | 8,000,000 | 45.492 / 140.363 / 4.374 | 8,000,633 / 8,002,463 / 8,000,635 | 3.168 / 2.156 / 3.409 |

Meh streaming-decode medians were respectively 8.638, 8.478, 23.233 and
4.952 ms; zlib 1.001, 0.671, 1.293 and 1.588 ms; Go 2.130, 1.864, 4.592
and 1.773 ms. These synthetic and repository inputs do not establish general
codec rankings. Peak RSS includes process/runtime, preloaded inputs and
fixture buffer allocation policies; it is not codec workspace alone. Full
samples, RSS, input hashes, drivers and build provenance were retained in
`/tmp/meh-compression-audit/` (`samples.tsv`, `summary.tsv`, `sizes.tsv`,
`inputs-binaries.sha256`, `provenance.txt`, `audit.go`).

All nine encoder/decoder combinations passed byte comparisons on each of
these four inputs, as did system gzip decoding of every encoder's output.
All three encoders used a ten-byte gzip header and eight-byte trailer, so
these size differences came from DEFLATE payloads.

### Correct maximum-length encoding and matcher bounds

The old lookup encoded 258-byte matches as length code 284 with extra value
31. [RFC 1951 section 3.2.5](https://www.rfc-editor.org/rfc/rfc1951#section-3.2.5)
assigns length 258 to code 285 with **zero extra bits**; code 284 covers
227–257. The decoders tested accepted the old representation, concealing the
encoding defect. The repetitive-text stream contained 31,005 such matches.
The correction removed 19,378 bytes, from **52,801 to 33,423** (36.7%).
It is applied to both the shared DEFLATE implementation and gzip's streaming
encoder. The residual text gap remains: Meh emits 123 dynamic blocks versus
two for zlib, paying repeated tree headers and limiting matches at boundaries.
Only stored blocks have DEFLATE's 65,535-byte size limit.

The seven-byte hash loaded eight bytes with only seven proven available.
Its callers now require eight readable bytes. A guarded-page regression failed
with SIGBUS before the correction and passes with native and LLVM builds.
A separate 1,048,560-byte, 64-symbol random input initially caused intermittent
native crashes; a debugger run and LLVM/address-sanitised runs succeeded.
After the bounds correction it passed 20 native runs and a system gzip
byte comparison. The guard test proves the invalid access independently of
allocation-layout-dependent crash behaviour.

Fifteen alternating baseline/candidate pairs, against the same preserved
binary baseline and identical inputs/runtime/flags, gave:

| Input | Baseline ms | Corrected ms | Change | Corrected gzip bytes |
| --- | ---: | ---: | ---: | ---: |
| Text/random/text | 71.611 | 71.682 | +0.10% | 2,689,792 |
| Repeated text | 91.559 | 91.094 | -0.51% | 33,423 |
| Compiler source | 66.986 | 67.028 | +0.06% | 284,402 |
| Random | 44.647 | 44.845 | +0.44% | 8,000,633 |

No material compression-speed loss appeared. Paired samples are in
`compression-pairs.tsv`. These are a separate timing cohort from the initial
three-implementation comparison. The exact four-byte encoding for a literal
zero followed by a 258-byte match is tested, with neighbouring lengths, raw
DEFLATE/zlib/gzip round trips and streaming parity. Both backends passed.
The existing gzip differential and gzip/tar/streaming suites also passed.

### Remaining opportunities

- Compare stored, fixed and dynamic costs independently. Fixed coding losing
  to stored does not prove dynamic coding will lose. The preliminary sampling
  shortcut can also miss locally compressible regions or skewed literal data.
- Cost larger/adaptive compressed blocks, preserving the 32 KiB history and
  splitting stored blocks at their actual format limit.
- Make the preliminary sampler jump directly between its three windows.
  Its current loop visits every byte position while skipping unsampled
  positions; an equivalent traversal could avoid that work on random blocks.
- Profile Huffman decode, table construction, bit refills and match copies
  separately. A nine-bit primary table already exists, but long-code fallback
  and primary-table construction still walk bits individually.
- Measure reusable working buffers and less allocation without conflating
  fixture buffering policies with intrinsic codec workspace.
- Keep portable native codecs as the baseline; Apple framework integration
  remains a separate format/compatibility and dispatch-cost investigation.

## Canonical Huffman tables and buffered bit reads

The retained decoder changes fill primary lookup entries directly from
canonical codes, replacing the old per-prefix bit walk during table
construction. The primary table remains nine bits and the class layouts are
unchanged. An exact, bounded refill also handles length/distance extra bits
without passing through the managed byte-reader call chain when the current
input buffer has enough bytes. If it cannot satisfy the request, it leaves
the reader untouched for the existing checked/refilling path. The streaming
inflater uses that same helper; short reads, truncation and trailer handling
retain their checked paths. No read-ahead or relaxed output limits were added.

A separate three-second sampling run on compiler-source inflation identified
bit-reader calls, table decoding and associated ownership traffic. Counting
actual data-code lengths found only 3,904 of 264,810 Huffman symbols (1.47%)
longer than nine bits in the Go-produced source reference, and none in the
repetitive-text reference. Both zlib- and Meh-produced source streams were
similar (1.37% and 1.43%). Most symbols already use the primary lookup;
a secondary-table experiment still needs CPU-cost and memory measurements.
The existing long-code fallback is retained.

Fifteen alternating baseline/final pairs per cell, using the original
preserved native executables and identical reference bytes, measured:

| Input | Inflate-memory ms, old → new | Reduction | Streaming ms, old → new | Reduction |
| --- | --- | ---: | --- | ---: |
| Text/random/text | 7.562 → 6.263 | 17.2% | 8.977 → 7.518 | 16.3% |
| Repeated text | 7.505 → 6.154 | 18.0% | 8.755 → 7.221 | 17.5% |
| Compiler source | 21.129 → 15.071 | 28.7% | 24.325 → 18.759 | 22.9% |
| Random | 3.206 → 3.053 | 4.8% | 4.842 → 4.547 | 6.1% |

Tables alone improved medians by 3.8–9.2% across these cells in an earlier
paired cohort; the final measurements include the buffered-refill changes.
No measured median regressed. At 15 samples the nearest-rank p95 equals the
maximum: source streaming was 49.096 → 31.890 ms, showing substantial timing
variation in both variants. Other final p95 values improved except random
streaming (5.356 → 5.415 ms, +1.1%). All samples were retained without filtering.

Median and maximum process RSS on the in-memory workloads matched baseline;
streaming RSS was 16 KiB lower in this cohort. These observations do not
establish a general workspace reduction. Native executable sizes changed
204,624 → 204,656 bytes for memory decode and 255,552 → 255,632 for streaming.
The full paired records and tail/RSS summaries are `decode-final_native-pairs.tsv`
and `decode-final-p95.tsv` in the audit directory.

Compression was checked again after all decoder changes, with fifteen paired
samples: mixed 74.394 → 74.549 ms (+0.21%), text 94.028 → 94.160 (+0.14%),
source 68.320 → 68.581 (+0.38%), random 45.340 → 45.318 (-0.05%). Output
sizes remained exactly those from the encoding correction. Records are
`compression-final-pairs.tsv` and `compression-final-summary.txt`.

### Fresh comparison after the changes

A final seven-round rotating comparison, again with two warmups, gave these
medians. Columns list **Meh / system zlib / Go** in milliseconds.

| Input | Compression | Inflate-memory | Streaming decode |
| --- | --- | --- | --- |
| Text/random/text | 75.623 / 60.629 / 9.222 | 6.296 / 2.220 / 3.985 | 7.584 / 1.044 / 2.170 |
| Repeated text | 95.349 / 19.353 / 11.033 | 6.155 / 2.133 / 3.811 | 7.420 / 0.722 / 1.900 |
| Compiler source | 66.838 / 29.398 / 9.501 | 15.251 / 1.498 / 5.034 | 18.196 / 1.327 / 4.669 |
| Random | 45.005 / 141.083 / 4.242 | 2.993 / 2.108 / 3.059 | 4.641 / 1.401 / 1.724 |

The codec gains are repeatable against the preserved native baseline; a
substantial gap to the reference decoders remains on compressible inputs.
The existing C++ compression fixture reserves its output before timing;
Meh and Go include output allocation. RSS also reflects those fixture choices.
The four input hashes and preserved baseline executable hashes were rechecked
unchanged after the comparison. All nine encoder/decoder combinations and
system gzip passed again for each input; all streaming variants' byte counts
also matched. Final comparison data are `comparison-final-{samples,summary,sizes}.tsv`.

An additional fifteen-pair comparison of the two final Meh backends used
identical inputs, library sources and flags. Here the direct backend was
faster: LLVM memory-decode medians were 7.681, 7.104, 17.752 and 4.578 ms,
and streaming medians 10.912, 10.603, 23.968 and 6.639 ms, respectively.
These are codec-specific results, not a general backend ranking.
The paired record is `decode-final_llvm-pairs.tsv`.

### Verification

Native and LLVM builds passed the gzip differential suite, system-gzip/tar
and streaming suite, and raw-DEFLATE/zlib package fixtures. Focused regressions
cover exact maximum-length encoding, neighbouring match lengths, raw/zlib/gzip
round trips, streaming encoder parity, guard-page input tails, canonical
Huffman codes from 1 through 15 bits at every byte alignment, malformed tree
rejection, and every truncated byte prefix of selected streams with non-zero
extra bits. These focused tests also passed LLVM AddressSanitizer with no
suppression settings and no findings. Linux was not exercised in this phase;
no shared runtime code or frozen bootstrap source was changed.

Final source and executable hashes are in `final-source-binaries.sha256`;
`verify-final.log`, `verify-truncation.log` and `packages.log` retain the checks.

## External corpus coverage and backwards-match correction

The pinned corpus in `gzip/corpus` adds Canterbury's eleven original
files, two complete Aozora poetry collections converted to UTF-8, and 264
ORACC SAA01 Akkadian texts rendered from supplied Unicode cuneiform spellings.
Archive and extracted-file hashes, source links and rendering rules are recorded
there; corpus data stays outside Git.

The first comparison stopped at Canterbury's `ptt5` fax bitmap: the existing
encoder produced an invalid CRC and 509,858 decoded bytes instead of 513,216.
An end-of-match probe could extend a 258-byte match backwards to **259 bytes**.
Encoding that unsupported length also allowed excess length bits into the
following distance. The backwards extension now caps the result at 258 in both
the shared DEFLATE and streaming-gzip matchers.

A sparse 2,240-byte regression with thirteen non-zero bytes reproduces the
failure without needing external downloads. It fails the previous implementation
with exit 10 (decoded length mismatch), and passes raw DEFLATE, zlib, gzip and
streaming-encoder parity checks after the fix. Native, LLVM and LLVM
AddressSanitizer runs pass, including the guarded-input-tail checks. No protection
findings were suppressed. This is a correctness correction, not a speed claim;
paired corpus measurements must use the correction on both sides.

Diagnostic material and the initial failed/partial benchmark are retained under
`/tmp/meh-compression-corpora`; the partial run is not an acceptance result.

## Adaptive long-code tables and multilingual corpus results

The retained two-level Huffman decoder keeps the nine-bit primary table and
adds a suffix table only for prefixes that need codes longer than nine bits.
Each suffix table uses its actual maximum remaining width (one to six bits).
Short-only trees retain the original allocation. No class layout or ABI changed.
The decoder tests after each input byte and retains the checked path for chunk
edges, malformed input and truncation; it does not read whole trailer bytes
speculatively. The raw fast path also checks an absent distance table before
accessing it.

Focused tests cover all 512 long-code primary prefixes, every bit alignment,
adaptive suffix widths, short-only allocation, independently constructed 10-bit
and 15-bit DEFLATE streams, tiny streaming reads, concatenated gzip members,
truncation and an invalid reference to an empty distance tree. Native and LLVM
functional/differential/system-gzip/tar suites pass; focused AddressSanitizer
checks pass without suppressions. The independent system decoder checks both
CRC and exact output bytes.

On the Apple M1 Max (macOS 26.7.1), fifteen rotating interleaved samples per file,
operation and variant measured the following **sums of per-file median times**.
Each file contributes one decode; Canterbury's spreadsheet therefore has a
substantial weight. All decoder variants receive identical Go 1.27.2 level-9
reference bytes. Both sides include the backwards-match correctness fix.

| Collection | Memory decode, old → tables ms | Change | Streaming, old → tables ms | Change |
| --- | --- | ---: | --- | ---: |
| Canterbury, 11 files | 41.863 → 30.995 | -26.0% | 51.256 → 40.096 | -21.8% |
| Aozora, two collections | 4.000 → 3.643 | -8.9% | 4.931 → 4.660 | -5.5% |
| ORACC, 264 texts | 2.130 → 2.023 | -5.0% | 2.670 → 2.530 | -5.2% |

Individual memory-decode reductions range from 1.6% to 45.9%; Canterbury's
`kennedy.xls` has the largest gain. The sum of compression medians changes by
+0.37% across all fourteen inputs. Every Meh encoder variant produces identical
bytes on these inputs, and every decoder passes the cross-encoder checks.

Counting actual literal/length/distance/end-symbol lookups in those reference
streams gives 579/49,995 (1.16%) codes longer than nine bits for *春と修羅*,
258/31,279 (0.82%) for *月に吠える*, and 379/39,952 (0.95%) for SAA01.
The spreadsheet has 25,968/247,443 (10.49%) and the SPARC executable
1,021/13,620 (7.50%). UTF-8 cuneiform is useful language/byte-distribution
coverage; these particular texts are not the harshest long-code workload.
These counts exclude the code-length alphabet used to describe trees.

### Memory in KiB

All gzip comparison displays now use **KiB (1,024 bytes)**; corpus summaries
retain raw bytes and include an absolute KiB difference from the first variant.
This avoids the previous rounding to whole MiB. A concrete memory-decode example
on the 164,025-byte *春と修羅* input is:

| Variant | Median ms | Median peak RSS, KiB | Difference from custom arm64, KiB |
| --- | ---: | ---: | ---: |
| Custom arm64, tables | 2.254 | 1,840 | 0 |
| Register-allocation experiment | 2.148 | 1,856 | +16 |
| LLVM, same sources | 2.806 | 2,272 | +432 |
| C++ zlib | 0.263 | 1,936 | +96 |
| Go | 0.886 | 4,832 | +2,992 |

These are whole-process measurements, including the fixtures' different input
and output allocation policies. This host's page size is 16 KiB; a one-page
change is observable but does not establish a general codec-workspace saving.
The adaptive table tests cap a complete 1,024-symbol, ten-bit table at 8 KiB,
a sparse mixed-width table at 2 KiB, and verify no secondary allocation for a
short-only tree. Memory-decoder executable size is 204,640 → 204,736 bytes;
streaming grows 255,632 → 272,336 bytes. These are not heap-size measurements.

### Custom arm64 and LLVM

With identical current codec sources, runtime sources, inputs and `-O2`, the
custom backend's summed medians are 231.501 ms for compression, 36.661 ms for
memory decode and 47.286 ms for streaming. LLVM takes 295.736, 45.253 and
64.786 ms: respectively 27.7%, 23.4% and 37.0% longer. This current comparison
does not reproduce a historical LLVM-to-custom slowdown; historical sources and
runtime changes need separate controls before attributing that earlier gap.
Both remain well behind the C++ zlib and Go implementations on these inputs.

The previously prepared register-allocation experiment takes 229.709, 34.601
and 43.992 ms: compression is essentially unchanged (-0.8%), memory decode
improves 5.6%, and streaming improves 7.0% against the current custom backend.
It remains a separate codegen experiment, not part of the Huffman change.

A separate three-second sample of Japanese-poetry compression puts 456 of 2,483
native leaf samples (18.4%) in list retain/release routines. Native code retains
calls to the short/long hash helpers; those symbols are absent from the LLVM
profile executable, whose callers contain the inlined operations. The native
matcher also writes expression temporaries to its frame despite keeping several
locals in registers. Ownership-call elimination, bounded scalar-helper inlining
and expression register allocation are concrete follow-up candidates. The
sampling run is not included in ordinary timing distributions, and instruction
counts alone are not an acceptance criterion.

Full per-file medians, p95, KiB/byte RSS and sizes are committed under
`gzip/corpus/results/`. Raw samples, exact executable/input hashes, build
and verification logs, source snapshots, code-length counts and separate profiles
are retained under `/tmp/meh-compression-corpora/`. The baseline and candidate
bundled-runtime comparison finds 907 identical function bodies and only the
three changed plus one added Huffman functions; core runtime code is unchanged.
The measured compiler remains the verified `b30ee605` binary above; the separate
experiment's compiler SHA-256 is
`735be047b645b155f2b7ffe1fc34760877fc124c575951bed62b763d3c3777bb`.
No installed toolchain, frozen bootstrap generation, version or tag was changed.

A separate fifteen-repeat confirmation on the four existing internal inputs
also passes all cross-encoder checks. Source memory decode improves
12.698 → 11.562 ms (8.9%) and streaming 15.384 → 14.136 ms (8.1%).
Mixed/text/random changes stay within 1.6%; their streaming changes stay within
0.4%. Compression's summed medians change 271.838 → 271.390 ms (-0.16%).
These runs use newly generated level-9 reference streams and must not be
compared directly with earlier cohorts' absolute times. Their full results and
input hashes are committed alongside the external summaries.

No median regression exceeds 5% in the eighteen-input acceptance set. Two
external p95 increases above 5% (`fields.c` streaming and `xargs.1` compression)
were rerun with fifteen alternating pairs: 495 → 455 microseconds and
2.780 → 2.736 ms respectively. Neither repeats; the original samples remain
in the record. The random-input memory-decode median is 1.6% slower, within the
small fluctuations seen on the unchanged stored-block path; its RSS differs by
one page. No runtime or ABI changes were required. Linux was not exercised.
