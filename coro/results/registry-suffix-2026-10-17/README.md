# Registry suffix initialisation trial

Not retained in the production runtime. A private runtime copy initialised
only the new suffix during registry growth: the following copy loop overwrites
all seven old-array prefixes before publishing new pointers. Initial allocation
still initialises everything; counts, IDs, allocation sizes, defaults and
publication ordering are unchanged. The patch and source hashes are retained.

One preserved source-63791ace compiler built both variants with balanced NEON
lowering, full static runtime and static standard library, at one fixed private
stdlib path. Application objects are byte-identical. Native registry growth,
join-waiter and cancellation-waiter tests passed at dynamic MEHPROCS=1/2/4/10;
LLVM registry growth passed at all four counts too. The growth fixture keeps
old completed handles, a parked target and two joiners across capacity doublings,
then tests cancellation and an unused ID inside the grown capacity.

Eleven alternating pairs per workload, worker count and task count ran without
profiling. All 352 checked executions completed with empty stderr. The summary
retains medians, nearest-rank p95 (maximum at n=11), and maximum peak RSS.
At 100,000 tasks, baseline/candidate median milliseconds are:

| Workers | Fanout | Spawnwarm |
| --- | ---: | ---: |
| 1 | 21.060 / 20.886 | 78.453 / 78.451 |
| 2 | 25.911 / 25.520 | 66.688 / 62.399 |
| 4 | 70.489 / 76.157 | 89.058 / 94.318 |
| 10 | 102.710 / 101.342 | 124.818 / 129.909 |

The one-worker gain is small and the multiworker observations have mixed signs,
including regressions above 5%. No repeatable aggregate gain or memory benefit
is established. The trial is rejected rather than promoted on instruction/store
count alone. These are initial eleven-pair observations; no fifteen-pair
confirmation is claimed. Preserve the slower cells and investigate the much
more frequent lifecycle critical section separately.
