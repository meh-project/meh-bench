# Reduce memory inflate match-copy overhead

This phase changes the private DEFLATE copy loop used by memory gzip, raw
DEFLATE and zlib decoding. The compiler and runtime are unchanged. The
baseline is `d8b4fecc`, including the preceding streaming-copy improvement.
All native builds use the verified compiler from `1b7290e9`, SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`,
`-O2`, the native NEON pipeline and full static runtime/stdlib.

## Implementation and bounds

The earlier mixed-input memory profile attributes 43.6% of leaf samples to
`dfdeflateInflateCodes`, with its copy loop the largest group. Its nine
arguments prevent native local register allocation. Extracting just the
copy work into a four-scalar-argument helper gives that loop its own register
allocation while retaining all distance, output-limit and capacity checks
in the caller.

Distances one, two and four build an eight-byte repeating pattern from one,
two or four input bytes using shifts and OR, replacing eight modulo/shift
iterations. For distances three, five, six and seven, the helper first emits
up to nine, ten, twelve or fourteen bytes respectively. Those distances are
whole multiples of the original period and at least eight bytes wide. Each
subsequent word load therefore reads entirely initialised output and produces
the same repeating bytes as the original back-reference. Short matches stop
in the seed loop; remaining tails use byte copies. There are no speculative
wide reads or writes beyond the requested output.

The four short cases use direct arithmetic instead of checked division.
This keeps the helper a leaf for native register allocation in programmes
using coroutines too. There is no inline directive, compiler change, new
buffer or heap allocation. The streaming decoder, Huffman lookup and refill
logic, CRC implementation and encoder source are unchanged.

## Experiments and measurement

The initial table-object trial reduces the main decoder's argument count
and enables register allocation, but pilot gains are only around 1%, with
ambiguous or worse small-input observations. It is not retained. Extracting
the existing copy algorithm improves mixed/text pilots by 11%/17%. An initial
word-copy variant uses too many loop temporaries and loses most of those
ordinary-input gains despite improving periodic inputs over 70%. Removing
those temporaries restores the ordinary gains. The final variant also removes
the unnecessary checked-division call for the four bounded short periods.
Source snapshots and observations for every trial are archived.

Canonical memory timing uses the unchanged repository fixture: preload the
compressed file, time `gzip.Gunzip`, then write and verify the decoded output.
Each cohort rotates baseline, candidate and an identical-file baseline control,
with two warmups per input. Every execution verifies the output's SHA-256
against the original. Source, executable and input identities are guarded;
no builds or profiles overlap timing. Paired intervals use 10,000 median
resamples with fixed seed 20261018.

A separate fixture warms a single coroutine worker before timing one decode
inside a joined task. Its interval includes task spawn and join. It uses
`MEHPROCS=1`, identical input/output checks and identical-file controls. These
measurements assess this decoder in a coroutine programme, rather than general
scheduler throughput.

The statically linked compression executable retains decoder code, so its
instruction section changes even though the encoder is untouched. Ordinary
compression is checked separately, including exact compressed-output identity.

## Correctness

The new test driver uses a temporary public wrapper inside a copied, trusted
stdlib to call the real private helper. This preserves the production helper's
native optimisation eligibility. Marking an extracted copy `@unsafe` would
disable that allocation and miss the relevant code path. The wrapper never
enters the production library's API.

The independent reference derives every output byte directly from the original
period, rather than copying from its own generated output. There are 17,871
guarded cases covering all lengths zero through 258, 23 distances and three
alignments, with the logical output ending at an inaccessible page. Another
78 cases cover full-window distances 32,767 and 32,768. Every case verifies
the complete original prefix as well as output. The driver checks native,
LLVM and native coroutine builds, including zero-leak reports.

The earlier compact variant passes both full native/LLVM gzip differential
and streaming/tar suites. The final leaf variant is checked again with the
same core codec, malformed-input, secondary-Huffman and streaming/tar checks,
plus all three guarded-copy modes. Unchanged compression kernels retain their
preceding full-suite coverage.

## Retained results

Times below are medians from 75 rotating runs per variant per input. The
percentage is elapsed time saved, rather than throughput gained. Full tables
include paired bootstrap intervals and identical-baseline controls.

| Input | Memory baseline → candidate | Time saved | Joined-task time saved |
| --- | ---: | ---: | ---: |
| Mixed, 7,999,998 bytes | 5.316 → 4.535 ms | 14.7% | 12.9% |
| Repeated text | 5.851 → 4.667 ms | 20.2% | 18.5% |
| Compiler source | 11.662 → 11.138 ms | 4.5% | 4.3% |
| Period 1 | 6.204 → 4.271 ms | 31.2% | 28.9% |
| Period 3 | 22.516 → 5.499 ms | 75.6% | 75.3% |
| Period 5 | 23.081 → 5.693 ms | 75.3% | 74.9% |
| Period 7 | 23.640 → 6.097 ms | 74.2% | 73.7% |

The mixed-input paired memory interval is −16.38% to −14.56%; all 75
candidate pairs are faster. Other ordinary corpora generally save 1–6%.
Random, grammar and xargs memory cases receive 375 runs, as do random,
fields, grammar and xargs coroutine cases. Random, grammar and xargs do not
establish a gain. Grammar's ordinary median is 1 µs higher against the first
baseline label but tied against the identical control; the latter interval
includes zero. No repeatable loss is established against both baseline labels.

Ordinary compression receives 75 runs on all 22 inputs. Alice's small apparent
loss receives 375 runs: the candidate median is 0.26% lower than baseline and
0.09% lower than control, with both paired intervals including zero. No
compression speed gain or repeatable loss is claimed. Every compressed output
is byte-identical to baseline; warmups also decode through system gzip.

Peak RSS medians for memory and joined-task decode are one 16 KiB page lower
on all 22 inputs; compression medians are equal. There is no new buffer or
heap allocation. This is not evidence of a 16 KiB reduction in decoder
workspace. The native main decoder's frame shrinks from 800 to 624 bytes,
while the helper adds 288 bytes: combined copy-call frames grow by 112 bytes.
The memory executable's instruction section grows by 428 bytes (0.29%);
its linked file grows by 48 bytes. Compression also retains those extra
428 instruction bytes, despite unchanged encoder source.

## Complete competitor benchmark

The unchanged memory fixture times the full decode including allocation,
Huffman decoding, match copies and checksum verification. Input loading and
output writing are outside the interval for all implementations. This is
neither a copy-loop microbenchmark nor a streaming-decode measurement.

The final comparison uses 15 rotating runs per implementation on all 22 inputs,
with two warmups and SHA-256 verification on every execution. Go 1.27.2 is
built from the repository's benchmark module; LLVM 23.1.3 builds the C++ fixture
against system zlib 1.2.12. Both target arm64. Hardware is an Apple M1 Max
running macOS 26.7.1. No other benchmark or build runs concurrently.

| Input | Meh | Go | zlib | Meh / Go |
| --- | ---: | ---: | ---: | ---: |
| Mixed | 4.597 ms | 3.992 ms | 2.212 ms | 1.152× |
| Random | 3.162 ms | 3.154 ms | 2.083 ms | 1.003× |
| Compiler source | 11.291 ms | 4.807 ms | 1.385 ms | 2.349× |
| Repeated text | 4.705 ms | 3.841 ms | 2.107 ms | 1.225× |

The earlier comparison built the same Go source as a standalone programme,
measuring mixed at 4.430/3.602/2.104 ms, or Meh 23.0% slower than Go. That
cohort and its executable identity are archived separately. The final module
build matches the repository benchmark invocation. These are separate cohorts;
their difference is not attributed to a compiler flag or claimed as a gain.
The final medians beat neither competitor across the 22 inputs. Performance
parity is therefore not established, and the mixed-sample gap is not a claim
about the complete corpus. These competitor measurements use fewer repeats
than the baseline/candidate acceptance checks.

Process peak RSS on mixed is 12,353,536 bytes for Meh, 25,083,904 for Go and
20,627,456 for zlib. These totals include runtime and input/output buffers.
Meh samples peak RSS before output writing; Go and C++ sample afterwards,
so these are not matched measurements of decoder workspace.

## Evidence

The adjacent TSVs retain final memory, coroutine and compression pairs,
375-run checks, competitor medians and code identities. `evidence.tar.gz`
contains all pilot and confirmation samples, controls, runners, source
snapshots, build logs, disassembly and correctness logs. `SHA256SUMS` covers
the published files. Absolute temporary paths in archived manifests identify
the original runs; they are not required installation paths. The input
manifest records raw and reference-gzip hashes. The mixed reference header
uses `mixed.input`; its filename differs from earlier `sample.bin` references
without changing the decoded content or DEFLATE payload.
