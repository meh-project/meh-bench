# Reduce streaming inflate copy overhead

The retained change is in Meh's gzip decoder. The compiler, runtime, encoder,
compressed bytes, history-window size and stream buffers are unchanged. Builds
use the verified third-generation compiler from `1b7290e9`, SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`,
`-O2`, the native NEON pipeline and full static runtime/stdlib.

## Profile and implementation

The input is the existing 7,999,998-byte mixed fixture. System gzip `-9`
produces a 2,690,099-byte reference. Three-second, one-millisecond sampling
profiles use ordinary optimised code with `--strip=never`, avoiding
`--profile-symbols`, which disables scalar inlining. The sampling fixtures
repeat decoding 1,800 times and check each result's size. Streaming opens and
closes the file on each repetition; memory decoding preloads the compressed
input, then writes its final result for exact comparison. Sampling is
separate from timing. macOS inspection requires running the sampler outside
the sandbox. The initial argument-count and sandbox failures are recorded.

Native symbol addresses map all 2,497 streaming leaf samples and all 2,462
memory leaf samples. Streaming match emission accounts for 911 samples
(36.5%), stored-block emission for 360 (14.4%), and native CRC updates for
375 (15.0%). Huffman decoding accounts for 143 and extra-bit reads for 121.
In memory decoding, the main code loop accounts for 1,074 samples (43.6%),
stored copies for 297 (12.1%) and native CRC for 444 (18.0%). These are sampled
shares, not exact component timings.

The streaming decoder keeps its match-window cursor in a local, publishing it
once after copying. Its existing 64-byte path now uses eight explicit
load/output-store/window-store groups with three precomputed base addresses.
Stored blocks gain the same 64-byte path. Eight-byte and byte tails remain.
The existing match-distance and ring-boundary checks bound every wide access;
load/store ordering preserves overlapping LZ77 copies. There is no new NEON
code or content-selection heuristic.

A span-based rewrite was rejected after the 15-run pilot: text slowed 1.8%
and period-one input 4.0%. The match-only unroll improved mixed/text medians
7.4%/10.4% in 75 runs, but 375 runs exposed a small stored-only random-input
loss (0.3% median, paired intervals above zero against both identical-file
baseline labels). Adding the stored-block path addresses that loss directly.
An initial generated prototype used the cursor before its declaration; the
compiler rejected it, and the declaration order was corrected before timing.

## Measurements

Apple M1 Max, macOS 26.7.1. Each cohort uses two warmups and rotating
baseline/candidate/identical-baseline controls. The ordinary streaming fixture
opens the file before timing, includes source reads, gzip reader creation and
`io.Copy` to a discard writer, and closes the reader/file afterwards. Every
execution checks the byte count and checked gzip trailer. Source, executable
and input identities are guarded. No builds or profiles overlap timings.

The private-stdlib final candidate has 75 runs on all 22 existing inputs,
followed by 375 runs on five ambiguous inputs. Mixed input improves from
6.249 to 5.618 ms (10.10%), random from 4.389 to 3.844 ms (12.42%), text from
6.694 to 6.000 ms (10.37%), and source from 13.634 to 13.384 ms (1.83%).
Periodic inputs improve 16.9–21.5%. No repeatable slowdown is found; the two
smallest ambiguous results have paired confidence intervals including zero.
No gain is claimed for those inputs.

The final checkout-path build is separately confirmed with another 75 runs
on all 22 inputs. Its medians are:

| Input | Baseline | Candidate | Less time |
|---|---:|---:|---:|
| Mixed | 6.282 ms | 5.654 ms | 10.00% |
| Random | 4.387 ms | 3.839 ms | 12.49% |
| Source | 13.660 ms | 13.398 ms | 1.92% |
| Text | 6.693 ms | 6.011 ms | 10.19% |
| Period one | 24.895 ms | 20.616 ms | 17.19% |
| Period three | 25.303 ms | 19.867 ms | 21.48% |

All 22 medians are equal or better. Grammar and xargs have paired intervals
including zero, consistent with the preceding 375-run checks; no gain is
claimed for either. Peak RSS medians match the baseline on every input.

Intervals use 10,000 paired median resamples with seed 20261018. All
intermediate variants, ordinary observations and identical-file controls
are retained. No Go/zlib timing comparison was rerun in
this phase. The supplied Go streaming measurement is still substantially
faster; these results do not establish restored parity.

## Correctness and resources

The added regression model checks 1,056 match cases with overlapping
back-references, distances through the full 32 KiB window, ring boundaries,
zero/short output spans, clipped lengths, resumed matches, exact history
contents and surrounding output sentinels. A further 98 stored-copy cases
cover nonzero source/destination offsets, tails and up to 65,535 bytes across
multiple history wraps.

Both native and LLVM full gzip differential suites and streaming/tar shell
checks pass, including the new model cases, guarded match tables, truncated
inputs, long Huffman codes, concatenated members, limits and trailer checks.
An independent checked streaming writer compares every decoded byte against
all 22 original inputs using the final checkout-path build. The repeated
memory-profile fixture's final output also matches the original mixed input.

The streaming benchmark's instruction section grows from 206,028 to 207,808
bytes (1,780 bytes, 0.86%); the private linked executable remains 272,320 bytes.
The code adds no heap allocation or buffer space. The match frame grows from
288 to 384 bytes and the stored-copy frame from 304 to 400 bytes. These
helpers are called sequentially. Private-stdlib RSS medians were one 16 KiB
page lower on all inputs; the final checkout-path build removes that
difference. No general memory saving is claimed. Its symbol-bearing build
has exactly the same instruction-section hash as the stripped executable.

See [final paired results](production-confirmed-baseline-candidate-paired.tsv),
[identical-baseline controls](production-confirmed-baseline-control-paired.tsv),
[code identities](code-identities.tsv), and the
evidence archive (`evidence.tar.gz`; see [archive inventory](../../../selfhost/results/raw-archives.tsv)) for raw tables, source snapshots,
profiles, validation logs and reproduction scripts. The archive contains
29,700 timed executions across all trials; all warmups are additional. It
excludes compiler/executable files, generated caches and copied input data.
