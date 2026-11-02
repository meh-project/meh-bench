# Cumulative gzip decoding gains

This directly compares `d8b4fecc` with `43671991`, covering four codec speed
changes: `07216043` (memory match copies), `f72009c0` (memory table lookups),
`c5ee98bc` (streaming numeric copies) and `43671991` (streaming table lookups).
It measures the endpoints together rather than multiplying earlier results.
The interval also includes the buffer ownership repair `a0aa4875`, boundary
tests and benchmark documentation. No new implementation is introduced here.

Complete mixed-input decoding takes 21.2% less time in memory, 10.7% less when
streaming and 16.4% less inside a joined coroutine. Repeated text improves by
28.2%, 15.3% and 21.9%. Every non-random input improves against both baseline
controls. Random memory and ordinary streaming results remain ambiguous;
coroutine random decoding improves by approximately 2% against both controls.
These are elapsed-time reductions, rather than increases in throughput.

## Method and verification

Hardware is Apple M1 Max running macOS 26.7.1. Both endpoints use NEON,
`-O2`, the full runtime and static runtime/stdlib linkage. Each endpoint's
complete library is staged at the same source path, with the same fixture
paths and isolated build caches. Baseline and candidate use the previously
verified native compilers, respectively:

- `6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`
- `26fbc5dda3d24f275f04320b14a5e3b76d8420239afb0916ea5ec60b5cf4eaaa`

The compiler change between them repairs buffer ownership. Its native
fixpoint, ABI and leak checks are recorded in the
[ownership evidence](../../../darwin-arm64/performance/results/buffer-ownership-2026-10-19/README.md).
Native/LLVM codec and tar verification, table boundary cases and exact
coroutine output checks for the final implementation are recorded with the
[streaming table change](../stream-lookups-2026-10-19/README.md).

Each of eight complete original inputs receives two warmups and 75 rounds of
baseline, candidate and an identical-executable baseline control, rotating
execution order. There are 5,400 retained timed executions and 144 warmups
across three modes, with no discarded samples. Builds and reports do not
overlap timings. Compiler, library, fixture, input and programme hashes are
checked before and after each cohort; library guards also cover each build.

Memory decoding preloads compressed bytes, then times complete `gzip.Gunzip`,
including checksum verification. Output writing is outside the interval;
every execution's decoded bytes are checked against the original SHA-256.
Ordinary streaming opens the file before timing, then measures reader creation,
source reads and complete `io.Copy` decoding to discard, including the trailer.
The coroutine fixture warms one worker and times the same decode inside a
spawned and joined task with `MEHPROCS=1`. File opening and closing are outside
both streaming intervals. Every streaming execution checks successful
completion and the decoded byte count; its timed discard writer does not
compare individual output bytes. The separate exact-output coverage is linked
above. Scheduler code is unchanged.

Tables show medians and their percentage change. The paired reports include
10,000-resample median bootstrap 95% intervals, seed 20261018, against each
control. All non-random intervals are below zero against both controls.
Random memory and ordinary streaming intervals include zero, so their small
median differences do not establish a gain. Coroutine random paired intervals
are [-2.39%, -1.43%] and [-2.87%, -1.97%]. Extended random-input checks for the
last individual change remain in its separate record; this cumulative check
does not replace them.

## Memory decoding

| Input | Before (ms) | After (ms) | Time change |
| --- | ---: | ---: | ---: |
| Mixed | 5.325 | 4.195 | -21.22% |
| Random | 3.118 | 3.117 | -0.03% |
| Compiler source | 11.473 | 9.630 | -16.06% |
| Repeated text | 5.872 | 4.214 | -28.24% |
| Period 1 | 6.283 | 3.953 | -37.08% |
| Period 3 | 22.495 | 4.987 | -77.83% |
| Period 5 | 22.675 | 5.068 | -77.65% |
| Period 7 | 22.439 | 5.313 | -76.32% |

Peak process RSS medians rise 16 KiB on all eight inputs.

## Ordinary streaming

| Input | Before (ms) | After (ms) | Time change |
| --- | ---: | ---: | ---: |
| Mixed | 5.828 | 5.203 | -10.72% |
| Random | 4.101 | 4.076 | -0.61% |
| Compiler source | 13.588 | 11.594 | -14.67% |
| Repeated text | 6.194 | 5.244 | -15.34% |
| Period 1 | 20.963 | 5.826 | -72.21% |
| Period 3 | 20.051 | 5.684 | -71.65% |
| Period 5 | 20.124 | 5.836 | -71.00% |
| Period 7 | 20.193 | 6.318 | -68.71% |

Peak process RSS medians are unchanged on all eight inputs.

## Coroutine streaming

| Input | Before (ms) | After (ms) | Time change |
| --- | ---: | ---: | ---: |
| Mixed | 6.568 | 5.494 | -16.35% |
| Random | 4.342 | 4.259 | -1.91% |
| Compiler source | 17.620 | 13.332 | -24.34% |
| Repeated text | 7.146 | 5.578 | -21.94% |
| Period 1 | 29.458 | 6.106 | -79.27% |
| Period 3 | 29.449 | 5.996 | -79.64% |
| Period 5 | 29.658 | 6.185 | -79.15% |
| Period 7 | 29.600 | 6.627 | -77.61% |

Peak process RSS medians fall 16 KiB except for compiler source (-32 KiB)
and random (unchanged). Page-sized RSS differences are process observations,
rather than proof of a general heap saving. Buffers remain 32 KiB each.

## Scope and evidence

Mixed input contains 7,999,998 bytes, compiler source 1,262,514 bytes and each
other input 8,000,000 bytes. Periodic inputs repeat patterns of the named
length. [Input identities](inputs.tsv) retain both plain and gzip hashes.

This cohort does not retime compression or competitors. The separate
[75-run random comparison](../stream-lookups-2026-10-19/README.md#fresh-random-input-comparison)
at the final endpoint retains Go/zlib timings and RSS. Streaming still has a
substantial speed gap, and its RSS remains above zlib's in that comparison.
The ownership repair's 54–85% lower RSS for repeated compression is a separate,
bounded batch workload; it is not a result of these decoding timers.

The adjacent TSVs retain all samples, paired reports, guards and counts.
`evidence.tar.gz` contains the drivers, build logs, both complete library
snapshots and fixture sources. Executables, caches, copied inputs and decoded
output files are excluded. `SHA256SUMS` covers every published file except
itself. Earlier individual-change records retain their broader 22-input
checks and rejected trials.
