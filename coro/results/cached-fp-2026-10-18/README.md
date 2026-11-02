# Cached floating-point coroutine experiments

This is an experimental checkpoint against `79a07b71`. The candidate source is
preserved in `candidate.patch`; it has **not** been enabled in the repository
compiler. Broader workload, ABI/debug/protection validation and a refreshed full
native self-host fixpoint remain outstanding. These are generated numerical-code
results, not scheduler or registered spawn/fanout gains.

## Latest comparison

Apple M1 Max, Darwin arm64, macOS 26.7.1; LLVM 23.1.3. The unchanged four-task
`numeric_leaf.meh` fixture runs 16 million iterations per task, with eleven
rotating repeats and dynamic workers at 1/2/4/10. Builds use balanced optimisation,
the native NEON pipeline or LLVM, and static full runtime/stdlib. Preparation,
compilation and assembly inspection are outside timed execution.

Float64 median elapsed time, milliseconds:

| Workers | Committed baseline | Direct cached operands | In-place candidate | LLVM |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 148.405 | 104.240 | 64.738 | 60.529 |
| 2 | 112.500 | 79.204 | 48.957 | 45.814 |
| 4 | 112.565 | 78.886 | 48.863 | 45.654 |
| 10 | 112.620 | 79.217 | 49.083 | 46.004 |

The candidate reduces this kernel's median by 56.4–56.6% against the baseline
and 38.1–38.3% against direct operands alone. LLVM remains 6.7–7.0% faster when
expressed as candidate time overhead relative to LLVM. Candidate p95 times are
67.469/52.148/50.852/52.281 ms, versus baseline
152.532/114.502/116.892/132.022 ms. With eleven samples, nearest-rank p95 is the
largest observation; these are limited tail estimates.

Candidate and baseline process median peak RSS match at
1,696/1,744/1,776/1,904 KiB. Externally accounted RSS is retained separately.
The direct-operand executable reports 16 KiB more in this cohort; page/layout
variation is not evidence of an allocation improvement. Integer medians differ
by at most 1.1%, with no material median regression. The integer candidate remains
substantially slower than LLVM.

## Experiments and interpretation

- `performance`: admitting proven call-free numeric coroutine loops to existing
  register caches alone leaves floating-point timing flat.
- `performance-direct`: reading cached FP operands directly removes intermediate
  moves, improving FP medians by about 30% against its baseline.
- `performance-immediates`: adding general encodable FMOV literals to the direct
  operand variant makes FP medians 1.3–1.6% slower. This variant was rejected;
  fewer instructions did not improve execution time.
- `performance-inplace`: writes compound arithmetic results directly to the
  cached FP destination. `baseline` is the preserved forwarding builder,
  `direct` is the previous successful experiment, `candidate` adds in-place
  updates, and `llvm` uses the baseline builder's LLVM backend. This is the
  table above. Compare variants within each cohort, not absolute times across
  cohorts.

The candidate admits small numeric-only, call-free functions conservatively.
Calls, escaping addresses, managed values and cleanup remain excluded. Reserved
register checks can discard the cached version and regenerate the loop. Cached
writes are checked explicitly, including overlapping SIMD register views and
structured loads. Arithmetic order and existing division-by-two selection are
preserved; there is no fast-math assumption or vector reduction.

## Evidence and verification

Each cohort retains all samples, median/nearest-rank p95 summaries, process and
external memory in KiB, raw stdout/resource observations, builder/programme
hashes and runtime-object hashes. Family 0 is integer; family 1 is ordered
float64. There are 264/352/264/352 validated observations respectively, eleven
per family/worker/variant. All run outputs and empty stderr were checked.
Native runtime object contents match within each cohort; before/after standard
library source manifests match. Builder and programme hashes were rechecked
against the preserved binaries when archiving. Binaries and build caches are
excluded; recorded absolute paths identify the original experiment workspace.

The latest candidate passes the finite loop differential suite and 24 FP edge
configurations (stack/NEON/LLVM, four worker counts, ordinary/small arenas), with
zero leaks. Edge cases include signed zero, subnormals, infinities, NaNs,
self multiplication and literal division by two. Non-NaN results compare exact
bits; NaN payload equality is not required. Native and LLVM guard units pass.
The symbol-preserving object excerpt and `ASSEMBLY-VERIFIED` confirm that the
in-place instructions were emitted rather than silently falling back.

`fixtures/`, the original experiment drivers and four private-source manifests
preserve inputs and provenance. Drivers refer to the original local workspace;
they are records, not a portable one-command harness. Only the latest source
patch is archived here; older variants' binaries/source snapshots remain in the
experiment workspace. To check this archive from this directory, run
`shasum -a 256 -c SHA256SUMS`. From the repository root,
`git apply --check bench/coro/results/cached-fp-2026-10-18/candidate.patch`
checks the experimental patch against its recorded base without enabling it.
