# Arm64 numeric allocation and NEON comparison

Sources match `b48413c5`, on the same M1 Max / Darwin 25.6 arm64 / LLVM 23.1.3
host as the stack-pipeline rebaseline. The preserved candidate compiler was
built with stack lowering and implements all three comparison pipelines.
`compilers.sha256` records the identical executable used for candidate and
baseline program builds. The baseline uses `stack`; candidate uses `neon`,
including numeric-local allocation; LLVM uses its normal balanced pipeline.
`pipelines.tsv` retains these choices. Fixtures, checkout standard library,
full static runtime, static standard library and balanced flags match. Ordinary
timings ran sequentially after all compilation and protection work stopped.

Seven rotated samples of five checked executions give these wall medians:

| Workload | Stack (ms) | NEON/allocation (ms) | LLVM (ms) |
| --- | ---: | ---: | ---: |
| hot_loop | 98 | 98 | 128 |
| float_math | 72 | 72 | 96 |
| string_scan | 28 | 28 | 28 |
| interface_dispatch | 68 | 68 | 164 |
| numeric_arrays | 94 | 92 | 92 |
| numeric_maps | 214 | 4 | 214 |
| parse_records | 34 | 34 | 202 |
| syntax_tool | 84 | 84 | 158 |

Fifteen further rotated samples of twenty executions isolate the new map path:
stack 214.0 ms, allocation alone 214.0 ms, NEON/allocation 3.5 ms (61.1×).
This is a deliberately eligible independent uint64 XOR / float64 offset map,
including a scalar tail and final ordered checksums. The improvement combines
NEON operations, hoisted header/bounds/alias checks and pointer increments; it
is not a measurement of two-lane SIMD alone or a general numerical speedup.
Peak RSS across these repeats was 2,129,920 / 2,080,768 / 2,097,152 bytes,
respectively; these small differences do not establish a memory improvement.
The general workloads show no repeatable gain so far and no >5% regression
in this seven-sample set. LLVM comparisons describe these fixtures only.

`compiler-check-samples.tsv` contains seven rotated whole-compiler check runs
on the unchanged compiler source corpus, with exact stdout/stderr comparisons.
The stack-built compiler, NEON-built self-hosted compiler and source-matched
LLVM-built compiler have wall medians 6.97 / 6.94 / 10.07 seconds. The direct
change is only -0.4%, so the earlier roughly 2% preliminary improvement is not
claimed. Peak RSS was about 465 MB for all three. This is checking throughput,
not a measurement of code-generation cost. Per-fixture cold builds were single,
non-interleaved preparations and overlapped other verification builds; their
resource logs are not used to claim compiler-speed gains.

Native tests cover CFG joins, liveness, coalescing, 64-local pressure, mixed
register banks, spill sharing, swaps, zero rematerialisation, recursive/C calls,
policy fallbacks, vector tails against guard pages, partial and exact overlap,
unaligned inputs, NaNs, infinities, subnormals, signed zero, all four rounding
modes, short-source traps and scalar reductions/float32/signed-arithmetic
fallbacks. The native compiler self-builds and its second/third generations
have identical output under the repository's existing Mach-O normalisation.
The comparison modes remain internal; the normal default is still `stack`
while broader acceptance and the coroutine controls below are investigated.

The coroutine follow-up is recorded separately in `bench/coro/efficiency.md`.
Its application objects and runtime instruction sections are identical across
selectors. Some two/four-worker timing differences exceed 5%, and the follow-up
has mixed signs. These are unresolved scheduling/layout controls, not evidence
of an additional coroutine speedup. No scheduler or runtime fast path changed.
