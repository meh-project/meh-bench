# Investigate publishing small ready queues after parking

**Not retained.** Four private-runtime variants improve the existing four-task
numerical workload, but the registered lifecycle comparisons retain unresolved
regressions above 5%. Production runtime sources, thresholds, worker/descriptor
layouts and installed toolchains are unchanged. These are additional scheduler
experiments against the completed cached-FP codegen baseline, not new compiler
optimisations or accepted runtime gains.

## Changes and correctness boundary

The preceding [routing diagnostic](../runtime-rebaseline-2026-10-18/README.md)
suggested that small queues stay private and a global batch can hoard exposed
work. The prototype acts only after an ordinary registered coroutine parks,
after its context is saved and lifecycle/object locks are released. It never
reads the parked descriptor afterwards. It preflights a bounded worker-owned
ready list, excludes scoped and ID-free descriptors and active discovery guards,
keeps a local share and publishes remaining nodes using existing queue locks
and wake reservations. Explicit publication-disable settings remain respected.
A separate head-removal helper avoids counting transfers as local execution.

Variant | Ready limit | Additional restriction | Global dequeue/publication
--- | ---: | --- | ---
`candidate` | 16 | Fewer jobs than workers requires an idle peer | Take one when shard backlog is no larger than worker count
`candidate2` | 16 | Remove the idle-peer check | Same limited take
`candidate3` | 16 | Same as candidate2 | Restore original take; spread singleton publications across existing shards
`candidate4` | 4 | Same as candidate2 | Same limited take as candidate2

All variants exclude queues larger than twice the worker count when workers
are below eight. Registered IDs, joins, cancellation, reclamation and publication
locking are retained. New concurrency can increase per-worker cached storage;
no memory gain is claimed. The original proof/gates note is historical design
material, not evidence that its broader acceptance gates have passed.

`variants/` contains the exact helper and zero-context patch for each variant,
relative to the original runtime. Source identities and executable hashes are
archived. All use one preserved repository-source cached-FP compiler, balanced
NEON, full static runtime/stdlib, fixed input/output/stdlib paths and unchanged
benchmark inputs. The compiler is the native fixpoint third generation recorded
in the [integration checkpoint](../cached-fp-integration-2026-10-18/README.md).
Native caller objects match byte for byte in all twelve comparisons. The
runtime itself changes; output equality is neither expected nor asserted.

## Measurements

Darwin/arm64, Apple M1 Max. Dynamic workers 1/2/4/10. Numerical tasks execute
16 million iterations each; registered fanout/spawnwarm cover 1K/10K/100K tasks.
The registered inputs retain warmed pools and the existing forced-publication
override. Baseline/candidate execution order alternates each round. Ordinary
runs have empty stderr and validated results, separate from leak smokes and
nine subsequent statistics diagnostics. All seven cohorts are preserved:

Directory | Variant | Repeats | Ordinary executions
--- | --- | ---: | ---:
`pilot` | candidate | 3, full matrix | 192
`confirmation` | candidate2 | 11, full matrix | 704
`regressions` | candidate2 | 15, six selected cells | 180
`third-confirmation` | candidate3 | 11, full matrix | 704
`third-regressions` | candidate3 | 15, seven selected cells | 210
`fourth-confirmation` | candidate4 | 11, full matrix | 704
`fourth-registered15` | candidate4 | 15, all registered cells | 720

Total: 3,414 ordinary executions and 80 separate zero-leak smokes. Each cohort
has raw sample rows, a median comparison, and per-variant distributions with
median/p95/range and process RSS in KiB. Raw RSS bytes are retained. Nearest-rank
p95 is the maximum for all these small sample sizes; it is not a precise
population-tail estimate. RSS includes the whole process.

Candidate4's ordered-FP numerical medians, milliseconds:

Workers | Baseline | Candidate4 | Change | Baseline/candidate median RSS KiB
---: | ---: | ---: | ---: | ---:
1 | 64.412 | 64.435 | +0.04% | 1,696 / 1,696
2 | 48.926 | 32.896 | -32.76% | 1,744 / 1,744
4 | 48.885 | 16.984 | -65.26% | 1,776 / 1,808
10 | 48.801 | 16.972 | -65.22% | 1,904 / 1,936

Integer reductions are similar. Candidate2 also reaches about 65% at four/ten
workers, while candidate3's four-worker improvement falls to about 32%.
The idle check in the first candidate misses the four-worker cold case.
These ordinary numerical measurements support the work-distribution hypothesis,
with substantially smaller gains or costs depending on scheduler policy.
They do not justify retaining a variant that regresses the acceptance set.

In candidate2's 15-pair follow-up, 100K spawnwarm at ten workers rises from
132.234 to 142.801 ms (+7.99%), with median RSS 217,632 to 218,016 KiB.
Candidate3's follow-up has 10K ten-worker spawnwarm at 13.435 to 15.199 ms
(+13.13%) and 10K four-worker fanout at 3.664 to 5.361 ms (+46.32%).
Candidate4 reduces publication scope, but 10K four-worker fanout remains slower
in both cohorts: 4.910 to 6.600 ms, then 6.985 to 7.496 ms (+7.32%). Its full
15-pair registered check also has 100K two-worker fanout +8.77%, 10K ten-worker
spawnwarm +5.22% and 100K ten-worker spawnwarm +5.37%. Some other apparent
regressions disappear or reverse. Earlier identical-file controls demonstrate
substantial timing variation, but these results do not resolve the regressions;
none of the four variants is accepted.

Separate fanout statistics at 10K/four workers show only the established
128-item ordinary publication batches plus the initial seed in the three
candidate3 observations: the new small-publication path is not required for
variation in that workload. This narrows investigation towards hot-path code
shape, scheduling and existing variation; it does not prove a cause. Keep
profiling separate from ordinary timing and do not infer a universal speedup
from the numerical kernel alone.

## Verification and next work

Before archiving, every ordinary output was reparsed against its sample row,
including numerical completion, registered counts and required worker reports.
Paired sample completeness, compiler/input/program hashes, twelve caller-object
comparisons and eighty zero-leak smoke reports were verified. Build failures or
leak reports were not suppressed. Full functional/ABI, cancellation/relocation,
scoped fairness, sanitiser, fixpoint, install and Linux checks were not run for
these rejected prototypes; no production change relies on their correctness.

`evidence.tar.gz` retains raw streams, build/measurement logs, source manifests,
completion and validation files, and the unchanged benchmark inputs. Binaries,
objects, full stdlib copies and caches stay outside the repository. Drivers
retain original temporary paths as provenance. `drivers/summarise-distributions.rb`
can regenerate distribution tables when passed this record's directory.
`SHA256SUMS` covers published files.

Keep the numerical result as a target for a future policy, without repeating
these variants as new evidence. Investigate batching arena page commits next:
current refill allocates up to 64 contiguous slots under one arena lock while
committing newly crossed pages individually. A candidate must preserve free-list
order, mixed classes/chunk boundaries, committed-byte totals and partial progress
on failure; then measure unchanged lifecycle workloads before retention.
