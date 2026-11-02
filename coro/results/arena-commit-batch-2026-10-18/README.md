# Batch coroutine arena page commits

The runtime now commits the fresh, contiguous portion of an arena refill in
one request per chunk, then fills its slot array in the established order.
Recycled slots still come first. The final cursor, successful committed-page
extent, cache capacity, stack classes and ABI are unchanged. If a larger commit
fails, the allocator retries one slot so an available prefix can still be used.
No scheduling, registration, cancellation or wake policy changes are included.

This implementation checkpoint passes focused safety tests, arena stress and a
fresh native compiler fixpoint. Isolated installation, refreshed sanitiser
coverage and real Linux execution remain follow-up gates. Existing earlier
protection results are not presented as verification of this runtime change.

## Performance

Darwin/arm64, Apple M1 Max. One fixed cached-FP compiler builds both variants
with balanced NEON and full static runtime/stdlib, at fixed input/output/library
paths. The baseline is the runtime at `f88bfaad`; the candidate changes only
`coroArenaRawTake`. All three native caller objects match byte for byte.
Original registered fanout/spawnwarm inputs, pool warming and publication
forcing remain unchanged. Numerical inputs retain four tasks of 16 million
iterations. Profiling and leak smokes are outside ordinary timings.

In the full fifteen-pair native registered comparison, one-worker spawnwarm is:

Tasks | Baseline ms | Candidate ms | Change | Median RSS KiB, baseline / candidate
---: | ---: | ---: | ---: | ---:
1K | 0.627 | 0.567 | -9.57% | 3,984 / 4,000
10K | 6.744 | 6.154 | -8.75% | 24,000 / 24,016
100K | 80.216 | 75.086 | -6.40% | 217,328 / 217,344

The initial eleven-pair cohort also improves these cells by 7–9%. A separate
51-round check confirms 100K/one worker at 78.582 to 73.733 ms (-6.17%). Its
paired median change is -6.45%, with a descriptive 95% bootstrap interval of
-6.76% to -6.12%. Two extra labels execute the same baseline file at the same
absolute path; their median difference is -0.70%. The controls do not turn a
noisy result into a proof of no possible regression.

Multiworker timings vary substantially. The initial native cohort shows 100K/
two-worker fanout +29.75% and 1K/four-worker spawnwarm +56.56%; the fifteen-pair
cohort reverses both. The 51-round controls find -0.78% and -0.81%, respectively,
with matching or similar identical-file variation. The fifteen-pair cohort's
10K/four-worker spawnwarm +7.74% is investigated separately: 51 rounds are flat
within a wide paired interval, and 201 subsequent rounds give 6.067 to 5.750 ms
(-5.23%). The paired median is -5.14%, interval -7.55% to -2.07%; identical-file
controls differ by +1.76%. Thus the earlier >5% regressions do not repeat in
the longer checks. Preserve all cohorts when assessing this conclusion.

The native numerical medians stay within 0.5% in the eleven-pair full matrix.
The separate LLVM spawnwarm comparison also improves one-worker medians:
0.571 to 0.523 ms at 1K, 6.148 to 5.753 ms at 10K and 72.325 to 67.350 ms at
100K (6–8%). Its other median changes range from -9.44% to +4.49%. This is a
runtime improvement shared by the backends, not a change to native instruction
selection or a claim of universal throughput parity. No general fanout speedup
or memory saving is claimed. Native single-worker RSS differs by one 16 KiB
page; the corresponding LLVM medians match. Both native spawnwarm executables
have the same 327,680-byte text and 16,384-byte data segment sizes.

All ordinary samples and KiB distributions are retained:

Directory | Repeats | Executions | Scope
--- | ---: | ---: | ---
`timing` | 11 | 704 | Native registered and numerical matrix
`registered15` | 15 | 720 | All native registered cells
`controls51` | 51 | 816 | Four selected cells, two variants and two identical-file labels
`control201` | 201 | 804 | 10K/four-worker spawnwarm, same four labels
`llvm-timing` | 11 | 264 | LLVM registered spawnwarm matrix

Total: 3,308 ordinary executions and forty separate zero-leak smokes. Per-variant
`distributions.tsv` reports median, nearest-rank p95, range and median/maximum
process RSS in KiB; raw samples retain bytes. At eleven/fifteen samples p95 is
the maximum. At 51/201 repeats it uses ranks 49/191. The bootstrap resamples
paired relative changes 4,000 times with a fixed seed; it is descriptive local
evidence, not a universal bound or a benchmark-selection rule.

The first timing driver completed and validated all 704 runs but its final
hash check referenced a misnamed manifest. `timing/RECOVERY` records checking
complete unique paired rows and the actual executable/compiler/input manifests.
No timings were rerun or discarded. The original failing log and measured driver
are retained alongside the corrected driver.

## Correctness and verification

The new repository test extracts the actual candidate functions and common
arena helpers into an isolated unsafe module, with separately named globals
and mocked reserve/commit/lock/page hooks. Its fixed scalar reference checks:

- 4 KiB and 16 KiB pages plus the page-query fallback, all five strides,
  capacities 0–65 and invalid indices/null output.
- Recycled prefixes, untouched output sentinels, cursor/chunk/committed extents,
  chunk-table growth and allocator statistics.
- Address- and size-dependent commit failures, reserve failures, chunk edges
  and 120-step mixed-class sequences.

Native and LLVM match in 201,744 differential cases, with zero managed leaks.
Successful-path commit attempts fall from 323,332 to 16,377 across the unit grid.
The total including deliberately rejected larger requests is 1,220,889 versus
1,227,222: failure retries are included, not hidden. Removing prefix-progress
fallback makes the harness fail. These mocks verify allocator state and
requests; they do not prove that every OS leaves protections untouched after a
failed syscall. Requests remain within the allocator-owned reserved suffix,
and successful refills commit the same rounded extent as the scalar version.
Apple's [VM protection implementation](https://github.com/apple-oss-distributions/xnu/blob/main/osfmk/vm/vm_map.c)
was consulted for its validation/update passes; it does not substitute for
platform execution or failure testing.

The current candidate also passes:

- The 69-case coroutine argument/FP/cancellation/reuse/stack suite.
- All 32 coroutine leaf register/frame/call/worker/arena configurations.
- Existing benchmark-control semantics, including disabled workers/publication.
- Arena stress in single/two/four-worker, statistics, private, undersized,
  constrained, debug, none and aggressive modes.
- Native and LLVM shallow-stack reservation/RSS checks.
- Repository-source differential test and a native three-generation compiler
  fixpoint, with source hashes unchanged before/after. Normalised second/third
  digest: `a0e14e6473905f425d1fd80c3a660e1ac66874e541457a393c2c77e6cf000bbb`.

The stress driver is an archived copy of the existing suite with its root path
fixed and static linking selected so it exercises the candidate runtime. Other
existing test scripts receive the private stdlib explicitly or use the updated
repository stdlib. No installed toolchain, frozen generation or release artifact
is modified. No Docker/Podman executable was found locally; Linux execution is
not claimed.

## Evidence and follow-up

`evidence.tar.gz` contains raw outputs, build/validation logs, source and binary
identities, unit inputs, mutation evidence and fixpoint logs. Large binaries,
archives, caches, generated IR and the downloaded kernel source are omitted;
`artifacts.sha256` identifies the preserved runtime archives. `original.meh` and
`candidate.meh` retain exact source bodies; drivers preserve original temporary
paths. All ordinary outputs, complete paired sample sets, binary/source guards,
caller equality and forty zero-leak reports were checked before archiving.
`SHA256SUMS` covers published files.

The first unit setup accidentally put a downloaded C file beside its source;
that failing build is preserved. LLVM then exposed collisions between the mock
allocator globals and runtime globals. The extracted copy now uses a separate
namespace, as an isolated test should. `research/` preserves smaller ordinary
programme reproducers: a `coroArenaLock:uint64` global produces duplicate LLVM
globals with full runtime; an int64 global causes runtime type-analysis errors.
This existing compiler defect remains a separate correctness follow-up; the
new test does not claim to fix global namespacing.
