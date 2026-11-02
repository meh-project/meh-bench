# Reuse input words across DEFLATE hashes

The accepted-match insertion loop now loads one eight-byte input word and
derives both hashes from it. Hash helpers take a loaded value, with ordinary
locals at their call sites so the existing automatic inliner can expand them.
This is a codec-source change; the compiler is unchanged. Candidate history,
table-update order, block policy and compressed bytes remain identical.

The loop already proves eight bytes readable before each bulk insertion. The
short hash's final 32-bit mask discards the higher input bits; the long hash
uses the same loaded word as before. The bounded tail retains its four-byte
and eight-byte load checks. Input and hash tables are distinct allocations in
the matcher. No format, workspace allocation or public API changes are needed.

## Final-source measurements

Apple M1 Max, Darwin/arm64, `-O2`, NEON compiler pipeline, full static runtime
and standard library. Baseline sources are from `e19451d6`; retained source is
snapshotted in the evidence archive. Both builds use the verified automatic-
inlining compiler, SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`.
Libraries and caches are private to each variant. Timings exclude compilation,
profiling and diagnostic runs.

Fifteen rotating repeats first cover all 22 inputs. Confirmation uses 75
rotating repeats, five times the pilot count, on all inputs. A third label runs
the exact baseline executable as an identical-file control. Each cohort has
two warm-ups per input/label. Every run checks stable output size and hash;
first warm-ups decode to the original input. Compiler, source, executable and
input manifests are checked before and after timing.

Confirmation medians in milliseconds:

| Input | Baseline | Candidate | Time change |
| --- | ---: | ---: | ---: |
| Mixed | 44.859 | 43.946 | -2.04% |
| Source | 58.168 | 57.542 | -1.08% |
| Repeated text | 56.185 | 54.739 | -2.57% |
| `kennedy.xls` | 55.103 | 54.360 | -1.35% |
| `plrabn12.txt` | 39.448 | 38.731 | -1.82% |
| Period one | 55.148 | 53.773 | -2.49% |
| Period three | 54.685 | 53.835 | -1.55% |
| Period five | 55.336 | 54.417 | -1.66% |
| Period seven | 55.101 | 54.165 | -1.70% |

All 22 medians are equal or lower in this cohort. Paired median changes have
95% bootstrap intervals of [-2.52%, -1.75%] for mixed, [-1.19%, -0.37%] for
source and [-2.88%, -2.08%] for repeated text. All identical-file control
intervals span zero; no candidate interval establishes a slowdown against
either baseline label. Intervals resample per-round percentage changes 10,000
times with seed 20261018. They describe these observations rather than proving
universal performance. No speed gain is claimed on random input, which skips
the matcher, or on tiny inputs whose intervals span zero.

Three small-input p95 increases in the 75-repeat cohort were checked with 375
repeats, again five times as many, using the same three labels. They do not
repeat against the original baseline label:

| Input | Baseline p95 (ms) | Candidate p95 (ms) |
| --- | ---: | ---: |
| `fields.c` | 3.287 | 3.250 |
| `sum` | 5.275 | 5.203 |
| `xargs.1` | 2.915 | 2.899 |

`xargs.1`'s follow-up medians are 2.735 versus 2.741 ms (+0.22%), but its
paired median change is -0.11%, with interval [-0.33%, +0.22%]. No repeatable
loss or speed gain is established there. Both observations remain in the
record. Process median RSS is one 16 KiB page lower on all 22 inputs in the
75-repeat cohort. The separately rebuilt production fixture reports one page
higher RSS than the private candidate on the four internal inputs, so no
general process-memory or heap-workspace saving is claimed.

## Code generation and discarded variants

Instruction-section size is 208,408 → 208,412 bytes (+4). Executable size is
272,560 → 272,544 bytes (-16). The bulk-insertion frame shrinks from 672 to
592 bytes. Matched stripped/symbol-bearing instruction hashes verify that the
retained disassembly describes the timed code. The baseline leaves one long-
hash call in the match-search function; the final fixture has no remaining
out-of-line hash-helper calls. Its bulk loop has one input load instead of two.

An initial four-way pilot tests direct hash formulas using a shared input word,
packing the two candidate slots into one eight-byte store, and both together.
Packing does not improve the long-match cases and is discarded. Direct shared
formulas improve those cases, but duplicate the helper formulas. Refactoring
helpers to accept a nested load expression then introduces out-of-line calls:
the current inliner accepts local or literal arguments. A 75-repeat comparison
retains those intermediate observations, including small regressions; they are
not the retained implementation. Loading into existing scalar locals before
calling the helpers preserves reuse while enabling automatic expansion.

`hash-calls.tsv` records static helper-call sites for all relevant builds.
Sources, scripts, logs, manifests and representative disassembly are archived.
Further compiler work could safely broaden expression-argument inlining, with
evaluation-order, trap-location, code-size and register-pressure checks.

## Verification and competition

The retained source passes 3,108 independent guarded full-table comparisons on
both native and LLVM backends, including biased logical positions crossing
32-bit boundaries. Full native and LLVM gzip differential suites pass, including
4,436 quick-match cases, 10,341 raw match-length cases, 3,072 production range-
insertion cases, malformed-stream and Huffman checks. Streaming/tar checks pass.
All measured Meh variants produce identical gzip bytes on all 22 inputs.

The separately rebuilt production fixture is compared with pinned Go 1.27.2
default compression and zlib 1.2.12 level 6 in fifteen rotating repeats on all
22 inputs. `comparison-summary.tsv` retains medians, p95, RSS and output sizes;
`comparison-samples.tsv` retains every sample. These encoders need not produce
identical compressed bytes. Each output decodes correctly. Compiler, source,
fixture, input and executable identities are guarded, and zlib reports its
version during every run.

On mixed input Meh takes 43.248 ms, zlib 58.682 ms and Go 8.744 ms: Meh
uses 26.30% less time than zlib, while Go is 4.95x faster. Random input is
4.40x faster than zlib. Go remains faster on all 22 inputs, and zlib on 20.
Meh still produces smaller output than Go on 20 inputs. The full tables
retain the remaining differences rather than implying a general lead.

`evidence.tar.gz` excludes temporary binaries and build caches. Scripts retain
their original temporary paths and require the matching source snapshots or
baseline checkout. Earlier, final-source, targeted-tail and competition cohorts
each retain their own manifests. No installed tools, versions or tags changed.
