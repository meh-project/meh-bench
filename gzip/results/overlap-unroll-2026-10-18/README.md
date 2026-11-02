# Unroll overlapping gzip match comparisons

Both raw matchers now use their existing 64-byte unrolled comparisons for
distances below eight as well. Both ranges contain immutable input, and each
load remains inside the supplied limit. The complete-word and byte tails stay
in place. The implementation changes one condition in each module, without
changing buffers, allocation, match selection or compressed bytes.

Apple M1 Max, Darwin/arm64, macOS 26.7.1. All variants use the same verified
compiler (`cc9bb249` sources), NEON, `-O2`, full static runtime/stdlib and one
private stdlib/cache path. Baseline contains the preceding word-tail change;
the candidate differs only in the two conditions. Its complete matcher files
match the final checkout. Compiler SHA-256:
`b97f31c246cec4f0f40db212e8723987ee379001aaa353b89b61707b866aaf94`.

A fifteen-repeat pilot covers four internal inputs, fourteen pinned corpus
files and four short-period inputs. Two separate 51-repeat checks suggest a
small gain on the repeating patterns. Following the request to resolve small
differences with five times as many runs, the extended cohort uses **255
alternating pairs on all 22 inputs**, after two warmups per variant:

| 8,000,000-byte input | Baseline ms | Candidate ms | Median change | Baseline/candidate p95 ms |
| --- | ---: | ---: | ---: | ---: |
| Repeating `A` | 91.076 | 90.303 | -0.85% | 93.223 / 92.661 |
| Repeating `ABC` | 91.560 | 90.703 | -0.94% | 94.034 / 93.396 |
| Repeating `ABCDE` | 91.160 | 90.369 | -0.87% | 93.630 / 92.811 |
| Repeating `ABCDEFG` | 92.607 | 91.472 | -1.23% | 95.427 / 94.279 |

Each repeating pattern improves in both 51-pair checks as well. The initial
fifteen-repeat pilot was less clear, including a 0.58% slowdown on `A`; all
samples are retained. The extended cohort has 199–230 faster candidate runs
out of 255 per pattern. Bootstrap intervals for the median paired percentage
change exclude zero for all four; these measure sampling uncertainty within
this cohort, not every possible source of systematic variation. The driver
uses 10,000 pair resamples and a fixed seed. This is a specific small gzip
gain, not a general compression-speed claim.

An identical-file control runs the same candidate binary under both labels,
with 255 alternating pairs each on literary text and repeating `A`. Ratios of
medians differ by -0.01% and +0.04%; paired bootstrap intervals include zero.
An additional 51-pair check uses equal-length hard-link paths: repeating `A`
still improves by 1.01%.

The other eighteen extended-cohort median changes range from -0.47% to
+0.14%. The spreadsheet input is 0.14% slower (paired median +0.107%, interval
+0.037% to +0.183%); this small cost is retained explicitly rather than called
zero. Its pilot slowdown of 3.16% does not persist. Literary text's apparent
3.41% pilot gain also fails to repeat: its extended median is 0.10% slower,
with a paired interval spanning zero. The detailed tables retain p95 and RSS
for every input and every cohort.

Median process peak RSS is one 16 KiB page higher on all extended-cohort
inputs and in the equal-length-path check. Both executables remain
272,544 bytes; the candidate's text section is 36 bytes smaller. No codec
working buffers, capacities or object layouts change. This phase establishes
no memory saving, and does not identify the extra resident page's owner.

Every timed execution checks successful exit, exact result syntax and size,
and the two expected timing/RSS lines. Output hashes match across all variants
and repeats. System gzip independently decodes each variant on each input in
the first warmup to the exact original bytes. Corpus hashes pass. Timers cover
the codec operation, excluding file loading and output writes. No builds,
profiling, diagnostics or statistical analysis overlap timings; no samples
are discarded. Nearest-rank p95 is sample 243 at 255 repeats.

The pilot also tries flushing four complete token bytes with one 32-bit store.
Its apparent literary-text gain disappears in a dedicated 255-pair check:
39.857 / 39.858 ms. The earlier 51-repeat cohort is effectively flat on its
other selected inputs. That separate experiment is rejected; production token
emission remains unchanged.

The existing guarded regression exercises both production matchers at every
limit from zero through 258, short and overlapping distances, all mismatch
positions, alignments, non-zero offsets and full-window distances. Its
10,341 cases cover the newly selected unrolled path directly.
Native and LLVM pass those guarded cases, the 4,436-case sampler/table
reference check, the full gzip differential suite, length-code and guarded-tail
regressions, secondary Huffman checks, system gzip/tar and streaming suites.
Compiler/library source guards and measured binary hashes pass after checks.

The seven cohorts retain 15,576 timed executions and 304 validated warmups.

After the implementation commit, a fresh native three-generation compiler
build incorporates the updated gzip library used internally for embedded
assets and build caches. Second and third generations have identical
normalised content, with full compiler/library source guards passing:
`bfc3868b8e6b85f2f64d10ad98d3e3cc9080b93a4649d655e885b5b050c940c5`.
The final compiler also passes the 10,341 guarded matcher cases on native
and LLVM. `selfhost-evidence.tar.gz` retains this additional verification.

Raw tables retain all cohorts, including controls and the rejected flush
trial. `evidence.tar.gz` preserves commands, drivers, source snapshots/guards,
compiler/program identities, assembly and verification logs. Generated
binaries, full stdlib copies and caches are omitted. No compiler/runtime,
frozen source, installed toolchain, version or tag changes. No Linux or LLVM
timing claim is made.
