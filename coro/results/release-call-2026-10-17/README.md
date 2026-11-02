# Out-of-line metadata release-store trial

**Not retained.** On Darwin/arm64 only, a private runtime replaced the discarded
CAS in `coroLockRelease` with the existing `meh_stage2_mutex_unlock` leaf helper
(`stlr wzr, [x0]; ret`). Correct holders own a four-byte word set to one by
CAS0→1; release-store publishes their writes before the next acquiring CAS.
The helper neither parks nor allocates and preserves the coroutine register
contract. No native symbol, builtin, descriptor layout or publication ordering
was added or changed. Other platforms were not changed.

The builder is the third current-source native compiler at `a35948b8`, after
the three-generation fixpoint passed. Both variants use that same binary,
balanced NEON, full static runtime/stdlib and one fixed private stdlib path.
Caller objects match byte for byte. Native registry-growth/join/cancellation
checks and LLVM registry growth passed at 1/2/4/10 workers (32 checks).
Fifteen alternating pairs cover both registered workloads, both task counts
and all four dynamic worker counts: all 480 executions completed correctly.

At 100,000 tasks, baseline/candidate median milliseconds are:

| Workers | Fanout | Spawnwarm |
| --- | ---: | ---: |
| 1 | 20.941 / 20.720 | 78.040 / 77.751 |
| 2 | 25.682 / 25.368 | 70.025 / 63.205 |
| 4 | 73.977 / 75.207 | 89.016 / 97.707 |
| 10 | 101.999 / 100.886 | 133.563 / 156.013 |

Fanout is mostly flat; spawnwarm improves at two workers but regresses by 9.8%
and 16.8% at four and ten. Its ten-worker p95 also rises from 174.426 to
193.538 ms. Small RSS differences do not establish a general memory benefit.
The smaller instruction sequence therefore does not justify the out-of-line
call: call/clobber overhead and changed scheduling need consideration. These
measurements do not isolate their individual contributions.

Raw samples, summaries, compiler/program/source/archive hashes retain all cells,
including regressions. p95 is nearest-rank maximum at n=15. The production
runtime keeps its existing CAS unlock. An inline atomic-store or target-feature
experiment would need its own proof, measurement and portable fallback; do not
substitute the portable queue unlock blindly, since its wasm implementation is
a no-op.
