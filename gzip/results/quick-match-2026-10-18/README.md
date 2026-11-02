# Jump between gzip match-sampling windows

Retained: both preliminary match samplers jump across the unsampled gaps
instead of visiting every byte in a block. Sample order, three-byte reads,
hash-table updates and early-hit decisions are identical. Overlapping windows
still visit each position once. No compression policy, allocation, runtime,
compiler or frozen bootstrap source changed.

Apple M1 Max, Darwin/arm64, macOS 26.7.1. Both native executables use the
verified global-isolation compiler (SHA-256 recorded in the archive), current
checkout libraries, `-O2`, full static runtime and static standard library.
Baseline source is `d6a4a89a`; candidate changes only the two samplers.
The compiler's recorded source inputs still match the preceding verification.

Two warmups followed by fifteen alternating pairs per input, with no agent
builds, tests or profiling overlapping the acceptance measurements:

| Input | Baseline ms | Candidate ms | Change |
| --- | ---: | ---: | ---: |
| Text/random/text, 7,999,998 bytes | 72.309 | 68.177 | -5.7% |
| Random, 8,000,000 bytes | 43.939 | 31.683 | -27.9% |
| Compiler source, 1,262,514 bytes | 64.687 | 64.505 | -0.3% |
| Repeated text, 8,000,000 bytes | 92.094 | 92.326 | +0.3% |

The fourteen pinned external corpus inputs change by -0.6% to +1.3%.
Median peak RSS is identical between variants on all eighteen inputs;
no memory saving is claimed. Every compressed output is byte-identical across
variants and repeats. Independent system gzip decoding matches the original
bytes. All fourteen external input hashes match the committed corpus manifest.

At fifteen samples nearest-rank p95 is the maximum. Compiler-source candidate
p95 initially rises from 67.811 to 81.920 ms. A separate fifty-one-pair check
of the same binaries gives medians 64.661 / 64.841 ms (+0.3%) and p95
68.633 / 67.576 ms (-1.5%, sample 49). The initial tail observation is retained;
the longer cohort does not reproduce it. No samples were discarded.

The permanent regression extracts both real samplers and compares them with
an independent byte-by-byte reference: all 4,436 cases pass on native and LLVM,
including every span from zero through 1,100, full blocks, non-zero offsets,
overlapping windows, hash collisions and stale table entries. It compares
results and every table word, detecting changed traversal even on a miss.
The test is invoked by the existing gzip differential suite. Native and LLVM
checkout-static differential, codec/guarded-tail, Huffman, gzip/tar and streaming
suites pass. This phase adds no Linux execution or LLVM speed claim.

`samples.tsv` and `summary.tsv` retain the eighteen-input acceptance cohort;
`tail-*.tsv` retain the longer source confirmation. All times are workload-owned
nanoseconds and RSS columns are raw process-peak bytes, including fixture
buffers. `evidence.tar.gz` retains drivers, exact commands, identities, source
patch/snapshots and verification logs. Its separate preliminary cohort overlapped
test builds and is excluded from performance claims. Binaries and caches are
omitted. Coroutine and further ARM64 optimisation remain active follow-up work.
