# Larger gzip blocks: rejected unconditional policy

This private experiment addresses the compression-ratio gap with zlib. It
changes only the common input block size in deflate, one-shot gzip and the
gzip writer. Production block policy remains unchanged.

Apple M1 Max, Darwin/arm64, macOS 26.7.1; verified compiler from `6261b8b7`,
checkout library at `1ddc2d25`, NEON, `-O2`, full static runtime/stdlib.
Four sizes are tested: 65,535 bytes, and four, sixteen and 128 times that
size. Multiples retain the stored-block boundaries. Fifteen rotating
repeats follow two warmups per variant on all 22 existing inputs: four
internal fixtures, fourteen pinned corpus files and four 8 MB periodic
inputs. All 1,320 timed executions and 176 warmups are retained.

| Input | Baseline ms / bytes | Largest blocks ms / bytes | zlib bytes |
| --- | ---: | ---: | ---: |
| Mixed text/random/text | 67.527 / 2,689,792 | 283.154 / 2,709,629 | 2,690,088 |
| Compiler source | 63.507 / 284,402 | 58.258 / 283,773 | 275,040 |
| Repeated paragraph | 92.716 / 33,423 | 82.337 / 31,216 | 31,231 |
| Repeating A | 90.216 / 9,752 | 80.719 / 7,788 | 7,800 |
| Repeating ABCDE | 90.920 / 13,769 | 80.957 / 11,668 | 11,682 |
| Repeating ABCDEFG | 91.447 / 13,794 | 80.754 / 11,670 | 11,683 |

The zlib sizes come from the preceding [comparison](../competition-2026-10-18/README.md)
on the same inputs, using level 6. Larger blocks can match or slightly beat
zlib's ratio on these repetitive inputs, while also reducing runtime. They
do not close the ratio gap on compiler source.

The unconditional policy is rejected. Even the first increase to 262,140
bytes makes mixed input take 95.851 ms for only 493 fewer output bytes
(about 0.018%). Its peak process RSS rises from 14,024,704 to 15,581,184
bytes. The largest blocks take 283.154 ms, increase output size and raise
RSS to 44,384,256 bytes. This fails the requirement to preserve speed.

Every variant produces stable compressed hashes across runs. System gzip
independently decodes each variant/input warmup to the exact original
bytes. Streams differ between block policies, as expected. The raw tables
include all input sizes, nearest-rank p95 and process peak RSS. No samples
are discarded. These results justify investigating an adaptive policy or
Huffman-tree reuse; they do not justify a global block-size increase.

`evidence.tar.gz` retains the drivers, all three changed source files for
each variant, build logs and compiler/program hashes. Generated binaries,
caches and the full copied standard library are omitted.
