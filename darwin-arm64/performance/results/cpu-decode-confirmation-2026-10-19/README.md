# CPU and decode baseline confirmation

Seven alternating warm pairs of complete compiler builds and fifteen rotating
samples of five programme executions passed. All thirteen workloads were built
and checked with the preserved baseline direct compiler, candidate direct compiler
and matching candidate LLVM backend. Cold observations and separately instrumented
phase/RSS runs are kept apart from ordinary timing samples.

Input checkout: `6a73101999cf0f8eb0fbad300e384aefb8e02544`, clean throughout.
Apple M1 Max, generic ARM64 CPU, balanced optimisation, full static Meh runtime
and standard library. Dependency caches are cold per fixture/configuration during
preparation and warm for the repeated complete compiler builds. Timing runs are
serial. Clock and thermal state were not controlled or sampled; ordinary user
applications may contribute noise.

| Preserved builder | SHA-256 |
| --- | --- |
| Baseline | `c4d917da11b2a399b4e3de5cf00aa2bd39b338acef60f6a20475dcc28026ccf8` |
| Candidate | `e35a74fa94e5f7385dac66c39aea462aed4553b43e5594a3ec9f7f9587d44d0f` |

Both report `v0.73.2-dirty`. Complete contemporaneous source manifests for the
builders are unavailable. The checkout/source manifests identify their inputs,
not their original complete build sources. Do not attribute the aggregate speed
difference to one specific source change.

## Complete compiler builds

| Observation | Baseline | Candidate |
| --- | ---: | ---: |
| Warm wall median, seven samples | 104.93 s | 97.23 s |
| Warm wall range | 104.52–109.25 s | 95.40–100.19 s |
| Warm BSD peak RSS median | 925,597,696 bytes | 924,827,648 bytes |
| Executable file size, every build | 11,700,432 bytes | 11,700,432 bytes |
| Separate cold wall observation | 116.87 s | 106.86 s |
| Separate cold BSD peak RSS | 973,144,064 bytes | 972,537,856 bytes |

The median of paired wall changes is **-7.58%**. The paired bootstrap median
interval is -8.91% to -7.18% for this cohort. This statistic differs from the
ratio of the two unpaired medians. All seven candidate observations are faster.
Memory and output size are effectively unchanged.

Each builder's normalised compiler image repeats its own cold image; equality
between the two distinct builder outputs is not claimed. Every generated image
passes the reachability check. Both distinct cold images also build and execute
the compact-arena coroutine numeric fixture with a zero-leak result. Raw runtime
archive members repeat within each builder. Cross-builder equality permits only
the proved wrapper-filename cache-key difference in `__TEXT,__cstring`; all other
member bytes remain strict. See the
[runtime identity evidence](../../../../selfhost/results/runtime-identity-2026-10-19/README.md).

## Generated programmes

`runtime-summary.tsv` records every workload, including absolute medians, paired
percentage changes, cohort intervals and observation ranges. Most differences
are small with intervals crossing zero. `width_branches` again favours the
candidate: -1.31% paired median, interval -1.91% to -0.47%, following -1.21% in
the earlier seven-sample cohort. `interface_dispatch` is -1.82% in this cohort,
but its earlier observation had the opposite sign; no stable gain is claimed.

The initial numeric-maps result is a noisy +1.64%, interval -1.94% to +5.10%.
Its longer-batch follow-up is recorded separately rather than pooled with the
fifteen-sample set. Twenty-five rotating samples of twenty executions reuse the
validated original executables: baseline 4.517 ms and candidate 4.512 ms medians,
paired change -0.13%, interval -1.43% to +0.92%. This does not confirm a slowdown.
The different batch size reduces launch overhead per execution; absolute times
must not be compared directly with the earlier five-execution batches.
`maps-extension.tsv` and the derived-view policy retain this distinct cohort.
Other small observations remain qualified by their intervals;
there is no claim of universal runtime superiority or complete performance parity.

## Phase and memory diagnostics

These are separate cold profiling runs, including observer overhead. Their wall
times are not additional ordinary benchmark samples. RSS process-tree peaks are
simultaneous sums from process-table samples, not sums of individual child peaks;
sampling can miss the true maximum.

| Configuration | Diagnostic wall | Sampled compiler peak | Sampled tree peak | Executable bytes |
| --- | ---: | ---: | ---: | ---: |
| Baseline direct | 122.31 s | 973,144,064 | 1,136,001,024 | 11,700,432 |
| Candidate direct | 113.84 s | 903,315,456 | 1,132,036,096 | 11,700,432 |
| Candidate LLVM | 335.19 s | 6,497,566,720 | 10,703,323,136 | 25,266,960 |

The candidate direct target spends 61.116 s in emission, 18.697 s in reachability,
3.024 s in validation and 7.888 s in assembly. Target analysis has 1.910 s
exclusive time. Inclusive phase times must not be added to their child times.
The native cold baseline itself exceeds a strict 900 MB decimal compiler limit;
the rough guardrail therefore requires careful relative tracking, with compiler,
child and whole-tree memory reported separately.

`fixture-memory.tsv` retains separately instrumented warm compilation observations
for every fixture/configuration. `programme-rss.tsv` measures each programme
directly, independently of the runtime benchmark's batch shell. These are single
diagnostic observations, not allocation counts. Neither RSS series measures
live heap, allocation volume or maximum aggregate call-stack use; those remain
unavailable.

`static-summary.tsv` separates executable file bytes, the sum of loaded section
sizes including BSS, BSS, and explicit SP-subtraction observations. An individual
SP adjustment is not a proof of a complete frame or maximum call stack: large
frames can use multiple instructions. Full section tables and disassemblies are
retained.

## Binary-growth audit and next work

The measured static binary loads only system libraries and contains 10,852,600
bytes in `__text`; no embedded DWARF, LLVM bitcode or object-payload section was
found. Runtime archive section data totals 839,799 bytes before linking, so the
archive cannot explain most of the executable's size.

A separate audit of the installed shared compiler finds 987 text definitions
also exported by its linked `libmeh_std`, with no imports from that library.
Address-span estimates put these definitions at about 1.43 MB, not an exact
savings forecast. The direct emitter currently emits reachable stdlib functions
while the declarative build can also force the shared stdlib into the link.

The isolated Mach-O linker control proves that missing
`.subsections_via_symbols` retains an otherwise unused function despite
`-dead_strip`. It also proves that `.L` branch labels introduce false function-start
entries, while Mach-O temporary `L` labels do not. The stripped measured compiler
still has 111,256 bytes of function-start data. These findings identify changes
to test; full-compiler savings have not yet been measured. Data symbols require
separate treatment because they can supply useful dead-stripping boundaries.

Prioritise correct dynamic imports on macOS and Linux, retaining explicit static
flags and FreeBSD's existing static exception, plus correct Mach-O atom/label
metadata. Then continue the planned function-instruction reuse and bounded local
instruction selection. No compiler/runtime source changed during this baseline.

`evidence.tar.gz` retains raw samples, source/compiler/tool identities, flags and
cache policy, independent memory runs, per-workload disassemblies/section tables,
the binary audit, linker maps from the isolated probe, and analysis drivers.
Executable images and dependency caches are excluded. The previous seven-sample
record remains separate; no samples from its different checkout were pooled.

## Evidence reuse audit, 20 October 2026

The report's SHA-256 manifest passes, and the archive contains exactly the 6,351
files in its recorded inventory. Extracting it and running the preserved
`summarise-pairs.rb` on `builders-seven-pairs/samples.tsv` (compiler, seven pairs)
and `runtime-confirmation/measure/timings.tsv` (runtime, fifteen samples) reproduces
the published compiler and runtime summaries exactly. Runtime records cover all
thirteen fixtures and three backends, with fifteen samples of five executions
and zero status throughout. All 39 separate programme-RSS records match their
raw resource logs, expected stdout and empty stderr. Compiler profile completion
records remain available for all three configurations.

Reuse this completed baseline rather than repeat it because a later work log
mistakenly called it pending. This audit adds no performance samples and does not
resolve the missing original producer-source manifests described above. It also
does not replace comparisons against the immediate predecessor of a new change.
