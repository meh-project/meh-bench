# Registered-spawn publication outside the lifecycle lock

**Not retained.** The private runtime moved queue publication after releasing
the lifecycle lock in exactly the two registered spawn entry points. ID
assignment, live counts and registry insertion remained locked. Newly registered
descriptors are Runnable; cancellation marks them rather than recycling them.
Workers cannot complete them before dequeue, and the publication helpers do not
dereference descriptors after publishing them. Registered IDs, detach calls,
task counts and benchmark scheduling logic were unchanged.

The initial trial used the preserved source-`63791ace` compiler and eleven
alternating pairs. Confirmation used the C-argument-load compiler retained at
`d235d2bd` and fifteen alternating pairs. Both used balanced NEON, full static
runtime and static standard library, one fixed private stdlib path per trial,
dynamic MEHPROCS=1/2/4/10, and 10,000/100,000 tasks. Baseline/candidate caller
objects are byte-identical within each trial. Runtime source hashes and the
two-site patch are retained; no other runtime change was combined with it.

All 832 ordinary executions checked completion counts, zero exit and empty
stderr. Both variants in both trials also passed native registry growth,
join-waiter and cancellation-waiter checks at all four worker counts, plus LLVM
registry growth at all four counts (64 lifecycle checks). Profiling and builds
did not overlap ordinary timings. Raw samples and summaries retain every cell;
nearest-rank p95 is the maximum for both eleven and fifteen samples.

At 100,000 tasks, confirmed baseline/candidate medians in milliseconds are:

| Workers | Fanout | Spawnwarm |
| --- | ---: | ---: |
| 1 | 19.629 / 19.480 | 71.670 / 71.687 |
| 2 | 24.943 / 24.684 | 60.650 / 58.003 |
| 4 | 29.081 / 32.576 | 58.547 / 56.775 |
| 10 | 101.910 / 101.958 | 127.261 / 117.611 |

Ten-worker spawnwarm improves by 7.6%, but four-worker fanout is 12.0% slower.
Four-worker spawnwarm p95 also rises from 69.006 to 81.655 ms despite its lower
median. The initial four-worker fanout 100K result had the opposite sign
(28.298 / 27.789 ms), while its 10K cell was substantially slower; confirmation
reverses that smaller cell too. The mixed signs and tails do not establish a
reproducible aggregate gain or resolve regressions. Memory does not improve.

Shortening this critical section is therefore not promoted on contention counts
alone. Preserve these findings when considering atomic lock operations or queue
publication changes. No shared runtime change or Linux validation is claimed.

An 18 October follow-up audit found an additional trace/cancellation constraint.
`coroTraceEnqueueDecision` performs a raw read/modify/write of descriptor flags
at offset 108; `coroCancelMark` atomically sets cancellation bit 8 in the same
word. After registry insertion, an unlocked trace decision can overwrite a
concurrent cancellation request. These earlier untraced checks did not cover
that interleaving. The rejected unconditional publication patch therefore also
requires trace synchronisation before any future use. Production retains the
original locking. The later five-argument study separately tested a guarded
untraced-only variation and records its outcome.
