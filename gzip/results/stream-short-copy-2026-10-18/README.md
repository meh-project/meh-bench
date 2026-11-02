# Reduce streaming copy overhead

This phase changes gzip streaming relative to `990858b9`. The compiler,
runtime, encoder, memory decoder and buffer sizes are unchanged. Builds use
compiler `1b7290e9`, SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`,
the native NEON pipeline, `-O2` and full static runtime/stdlib.

## Implementation and safety

The reader calls private numeric match and stored-copy helpers using its local window
cursor and size. This removes per-match reference/ownership bookkeeping and
state reloads through the public emitter. It publishes the completed match's
cursor, window count and size before continuing, preserving the state visible
if later input fails. The public emitter uses the same helpers and retains its
clipping and metadata behaviour.

Ordinary matches and stored blocks retain their bounded 64-byte, eight-byte
and byte algorithms. Source/destination addresses include caller offsets once. For distances
one through seven and a clipped copy amount of at least 32, a new helper seeds
a whole multiple of the repeating period: eight bytes for distances one, two
and four; nine for three; ten for five; twelve for six; fourteen for seven.
Seed bytes use the original wrapped history lookup, updating output and
history in forward order. Subsequent eight-byte loads read output already
produced, with the seed length as their backward distance. Each source word
is fully initialised before loading, including overlapping matches.

Word stores require eight bytes of remaining output and a history cursor of
at most 32,760. Byte copies handle the ring boundary and tail, and word copying
resumes after wrapping. Distance validation, output limits, framing, checksum
and refill checks remain in place. The input, output and history buffers are
still 32 KiB each.

All three helpers take five numeric arguments and contain no body calls. Existing
native allocation keeps numeric locals in saved registers, including inside
coroutine programmes. Their coroutine entry checks can call stack growth
before those locals are assigned. No compiler change, inline directive or new
SIMD code is used. The ordinary reader frame grows from 608 to 640 bytes;
helper frames are 256 bytes for short copies, 320 for ordinary matches and
336 for stored copies. Public emitter wrappers are unreachable and omitted
from the timed fixtures. Ordinary fixture instructions grow by 48 bytes and
coroutine fixture instructions shrink by 124 bytes. No heap
buffer or codec-object allocation is added.

## Verification

The new guard test invokes the real private short helper through a temporary
trusted stdlib wrapper. It covers all lengths zero through 258, distances one
through seven and eight start positions: 14,504 cases per mode. Output ends at
an inaccessible page, with a checked prefix. Both ends of the actual 32 KiB
history ring are guarded on the measured platform. Expected bytes are derived
independently from the original period, and a full history comparison checks
untouched bytes. Native, LLVM and native-coroutine runs pass with zero leaks.

The metadata model covers 4,560 cases across both public-emitter and reader
paths, including every short distance, clipped/resumed copies, threshold sizes,
full-window distances, ring contents, cursor/count updates and sentinels.
A further regression verifies that a refill error after a completed match
preserves its count, history and size, and remains an error on the next read.
The models pass in native/LLVM codec checks and inside a coroutine.
The stored-copy model also checks both paths: 196 cases include ring wrapping,
offsets, metadata, sentinels and blocks up to 65,535 bytes.

Core raw/zlib/gzip differential, malformed/truncated, secondary-Huffman and
streaming/tar checks pass on both backends. Unchanged compression guard kernels
retain their previous full-suite coverage and are not rerun in this phase.
A checked writer compares every streamed byte with all 22 original inputs
inside a coroutine, with zero reported leaks.

Symbol-bearing and stripped final ordinary/coroutine candidates have identical
instruction sections. Memory and compression controls have identical dumped
section contents and addresses before and after the change; only non-section
executable metadata differs. No speed or memory gain is claimed for them.

## Experiments

The initial short-only helper saves 64–68% on periodic inputs, but enlarges
the ordinary emitter's frame from 384 to 528 bytes and has confirmed 0.3–0.7%
losses on several ordinary corpora. It is rejected. Extracting the ordinary
copy loop while retaining the public-emitter call improves coroutine pilots
but worsens ordinary ones, so that version is also rejected.

Packing three helper arguments into complex expressions leaves a 512-byte
emitter frame; using locals reduces it to 464. Shallow packing and a
precomputed destination restore 384 bytes, but 375-run checks still find
losses, including roughly 0.5–1% on small ordinary inputs and 0.7–0.9% on
mixed/text coroutine inputs. That version is rejected. The retained approach
uses straightforward numeric arguments directly from the reader instead.
Moving only match copies into that path saves 4.2% on mixed input and 10.7%
inside a coroutine, but a 0.2–0.3% random-input coroutine loss repeats with
375 runs. That intermediate version is rejected. Applying the same numeric
helper approach to stored blocks removes that loss in the final candidate.
Source snapshots, identities, disassembly and all valid timing cohorts remain
in the evidence. Frame changes alone are not isolated as the cause of losses.

One experimental build used a reserved parameter name and failed. Its runner
entered measurements with a stale preceding binary; that run was stopped and
its files were marked `.invalid`, excluded from every result and sample count.
Subsequent builds and timings ran as separate gated steps. An intermediate
correctness run was interrupted to preserve error-state publication and extend
the reader model before final validation; it supplies no final timing cohort.

## Measurement

Hardware is Apple M1 Max, macOS 26.7.1. The ordinary fixture opens its file
before timing, then times reader creation, source reads, complete checked
decoding and `io.Copy` to discard. Closing is outside the interval. The
coroutine fixture warms one worker first, then times a joined decode task
using `MEHPROCS=1`, including spawn/join and excluding file open/close. This
measures application work inside a coroutine; scheduler code is unchanged.

Cohorts rotate baseline, candidate and an identical-file baseline control,
with two warmups per input. Every execution verifies the byte count and gzip
trailer. Source, executable, compiler, fixture and input hashes are guarded.
No build, profile or report overlaps timings. Paired intervals use 10,000
median resamples with seed 20261018. Medians below cover complete inputs;
periodic inputs contain eight million bytes. Go/zlib comparisons remain in the
preceding stream-interface record; this phase makes no new competitor claim.

## Final results

The final candidate has 75 paired runs per input in both modes. Every input's
paired 95% interval is below zero against both baseline controls. No repeatable
loss remains. Earlier rejected variants' ambiguous or positive results receive
375-run checks; the final candidate has no ambiguous timing cell requiring an
extension. These results describe this machine and these inputs.

Ordinary mixed decoding takes 4.4% less time and repeated text 5.9%; joined-task
streaming takes 11.0% and 14.4% less respectively. Periodic inputs save
66.6–70.4% ordinarily and 76.2–78.1% inside a coroutine. Stored random input
saves 0.6% ordinarily and 2.0% inside a coroutine.

Ordinary process RSS medians rise 16 KiB on all 22 inputs. Coroutine medians
are unchanged on mixed/text/periodic inputs, rise 16 KiB on random input and
fall 16 KiB on the other corpora. These page-sized process observations do not
establish a general heap saving. They accompany a 32-byte reader-frame increase
and no new heap allocation or larger buffer.

### Ordinary streaming

| Input | Before (ms) | After (ms) | Time change | RSS change (KiB) |
| --- | ---: | ---: | ---: | ---: |
| mixed.input | 5.637 | 5.389 | -4.40% | 16 |
| random.input | 3.845 | 3.821 | -0.62% | 16 |
| source.input | 13.282 | 12.464 | -6.16% | 16 |
| text.input | 6.017 | 5.664 | -5.87% | 16 |
| haru-to-shura.utf8.txt | 2.583 | 2.424 | -6.16% | 16 |
| tsuki-ni-hoeru.utf8.txt | 1.756 | 1.658 | -5.58% | 16 |
| alice29.txt | 2.685 | 2.509 | -6.55% | 16 |
| asyoulik.txt | 2.464 | 2.302 | -6.57% | 16 |
| cp.html | 0.629 | 0.606 | -3.66% | 16 |
| fields.c | 0.435 | 0.427 | -1.84% | 16 |
| grammar.lsp | 0.346 | 0.343 | -0.87% | 16 |
| kennedy.xls | 11.419 | 10.589 | -7.27% | 16 |
| lcet10.txt | 6.768 | 6.308 | -6.80% | 16 |
| plrabn12.txt | 8.962 | 8.327 | -7.09% | 16 |
| ptt5 | 2.925 | 2.632 | -10.02% | 16 |
| sum | 0.851 | 0.814 | -4.35% | 16 |
| xargs.1 | 0.364 | 0.360 | -1.10% | 16 |
| saa01.utf8.txt | 2.376 | 2.232 | -6.06% | 16 |
| periodic-1.input | 20.802 | 6.165 | -70.36% | 16 |
| periodic-3.input | 19.708 | 6.041 | -69.35% | 16 |
| periodic-5.input | 19.880 | 6.174 | -68.94% | 16 |
| periodic-7.input | 19.879 | 6.639 | -66.60% | 16 |

[Paired baseline comparison](final-confirmed-baseline-candidate-paired.tsv),
[duplicate-control comparison](final-confirmed-control-candidate-paired.tsv),
[baseline/control comparison](final-confirmed-baseline-control-paired.tsv).

### Joined coroutine task

| Input | Before (ms) | After (ms) | Time change | RSS change (KiB) |
| --- | ---: | ---: | ---: | ---: |
| mixed.input | 6.437 | 5.728 | -11.01% | 0 |
| random.input | 4.234 | 4.148 | -2.03% | 16 |
| source.input | 17.511 | 14.418 | -17.66% | -16 |
| text.input | 7.034 | 6.019 | -14.43% | 0 |
| haru-to-shura.utf8.txt | 3.342 | 2.809 | -15.95% | -16 |
| tsuki-ni-hoeru.utf8.txt | 2.245 | 1.910 | -14.92% | -16 |
| alice29.txt | 3.529 | 2.895 | -17.97% | -16 |
| asyoulik.txt | 3.232 | 2.654 | -17.88% | -16 |
| cp.html | 0.759 | 0.689 | -9.22% | -16 |
| fields.c | 0.505 | 0.475 | -5.94% | -16 |
| grammar.lsp | 0.387 | 0.378 | -2.33% | -16 |
| kennedy.xls | 14.618 | 12.072 | -17.42% | -16 |
| lcet10.txt | 9.010 | 7.286 | -19.13% | -16 |
| plrabn12.txt | 12.001 | 9.623 | -19.82% | -16 |
| ptt5 | 3.731 | 3.053 | -18.17% | -16 |
| sum | 1.046 | 0.936 | -10.52% | -16 |
| xargs.1 | 0.415 | 0.402 | -3.13% | -16 |
| saa01.utf8.txt | 3.106 | 2.590 | -16.61% | -16 |
| periodic-1.input | 29.206 | 6.532 | -77.63% | 0 |
| periodic-3.input | 29.168 | 6.394 | -78.08% | 0 |
| periodic-5.input | 29.269 | 6.491 | -77.82% | 0 |
| periodic-7.input | 29.414 | 6.990 | -76.24% | 0 |

[Paired baseline comparison](coroutine-final-confirmed-baseline-candidate-paired.tsv),
[duplicate-control comparison](coroutine-final-confirmed-control-candidate-paired.tsv),
[baseline/control comparison](coroutine-final-confirmed-baseline-control-paired.tsv).

## Evidence

The archive (`evidence.tar.gz`; see [archive inventory](../../../selfhost/results/raw-archives.tsv)) retains all valid raw samples, configurations,
source/compiler/input guards, trial snapshots, scripts, validation logs and
disassembly. Deliberately marked `.invalid` stale-build files are retained for
transparency and excluded from every result and count. Final timing cohorts
are `final-confirmed` and `coroutine-final-confirmed`; earlier `direct-*`
cohorts belong to the rejected match-only version, not the retained code.
[Sample counts](sample-counts.tsv), [input identities](inputs.tsv),
[executable identities](code-identities.tsv) and
[unchanged control sections](unchanged-sections.tsv) are also available directly.
[SHA256SUMS](SHA256SUMS) covers every published file except the manifest itself.
