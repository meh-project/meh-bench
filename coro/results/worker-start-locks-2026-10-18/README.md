# Investigate coroutine locks during worker startup

This is a private candidate checkpoint against source revision `a78c3c19`.
Production runtime code remains unchanged. The candidate uses the atomic-count
mode, published before `pthread_create`, to decide whether state, wake, channel
and scope-group locks are required. The current worker-thread count is updated
after creation, so a newly created worker can run while that count is still zero.
Worker-array presence is used for the candidate's wake/initial-seed checks;
actual thread counts remain available for joining and reporting.

A deterministic private probe holds the creator before its first thread-count
increment until the new worker finishes testing the actual lock helpers. It
uses a bounded C atomic handshake, rather than a timed scheduling assumption.
Native and LLVM baseline/candidate builds pass sixteen configurations at
`MEHPROCS=1,2,4,10`, with zero managed leaks. Multiworker baseline probes observe
all tested helpers bypassing locks (mask 0); candidate probes observe all seven
lock cases taking locks (mask 127). Single-worker probes retain mask 0. The cases
cover state, wake, channel, scope-group, distinct channel pairs, sorted channel
orders with duplicates, and identical-channel pairs. This demonstrates the
startup window and the candidate's response; it is not a complete concurrency
proof or a permanent regression test.

Ordinary performance builds contain neither the handshake nor the probe.
The fixed compiler is the arena-batching native third-generation fixpoint;
three caller objects match byte for byte between variants. Both variants use
identical fixture inputs, full static runtime/stdlib, balanced optimisation and
the native NEON pipeline. Thirty-two zero-leak smokes and the coroutine argument,
leaf-allocation and benchmark-control suites pass. The latter suites use the
older cached-FP third-generation compiler; compiler sources are unchanged
between these checkpoints.

There are 3,848 ordinary executions: 704 in the eleven-pair full matrix, 720 in
fifteen-pair registered confirmations, 816 in four-label 51-repeat controls and
1,608 in four-label 201-repeat controls. Registered spawn/detach fixtures remain
unchanged. Controls A/B execute the same baseline file. All four summaries were
regenerated exactly and current input/compiler/program hashes match.

Selected longer confirmations:

Workload / tasks / workers | Baseline median ms | Candidate median ms | Change | Same-file control change
--- | ---: | ---: | ---: | ---:
Fanout / 10K / 2 (51 repeats) | 2.653 | 2.660 | +0.26% | -0.75%
Spawnwarm / 100K / 10 (51 repeats) | 130.716 | 129.410 | -1.00% | -0.25%
Spawnwarm / 1K / 10 (201 repeats) | 0.951 | 0.979 | +2.94% | -0.83%
Spawnwarm / 10K / 10 (201 repeats) | 11.305 | 11.416 | +0.98% | +1.40%

The initial >5% registered regressions do not persist in longer controls.
For the two 201-repeat cells, paired median changes are +1.46% and -0.18%;
bootstrap intervals are [-1.40%, +3.79%] and [-2.28%, +2.85%]. These establish
no throughput gain. Numeric medians differ by at most 0.12%, but candidate
numeric peak RSS increases by 64 KiB with multiple workers and 80 KiB with one.
Equal executable segment sizes do not explain resident memory. The cause is
unresolved, so the candidate is not integrated or accepted as a performance
improvement. Allocation, migration and resident-page explanations require
separate diagnostics. Broader cancellation, failure/retry and protection gates
also remain before integration.

The four directly readable summaries preserve medians; `memory-and-tails.tsv`
adds nearest-rank p95 and median/maximum peak RSS in KiB for every cohort and
label. Eleven samples give limited tail precision. Raw bytes and per-run output
remain in `evidence.tar.gz`, alongside private source variants, patch scripts,
build/measurement drivers, hashes, completion markers, safety logs and the
deterministic probe. Generated binaries, full library copies and caches are
omitted. Temporary absolute paths in research scripts document the original
runs and require adjustment for replay. No Linux validation is claimed.
