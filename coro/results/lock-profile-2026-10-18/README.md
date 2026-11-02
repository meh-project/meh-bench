# Reprofile metadata locks with the corrected Darwin clock

Sixteen separate diagnostics use the retained arena-batching runtime, dynamic
workers 1/2/4/10, 100K tasks and timer sampling rates 128/1024 for registered
fanout/spawnwarm. The compiler is from the isolated installation validated in
[the protection follow-up](../arena-commit-batch-validation-2026-10-18/README.md).
Root revision `81e4996f` identifies the profiler tools; the installed runtime's
source is the arena checkpoint `542fa972`. The staged source and executable/tool
hashes identify the actual inputs.

Every report is version 2, identifies `CLOCK_MONOTONIC_RAW` at reported
resolution 42 ns, and passes strict aggregation with no untracked hooks or
clock errors. The native four-thread accounting gate verifies 40,000 paired
samples; disabled instrumentation remains silent. Full reports were independently
reaggregated to reproduce `summary.tsv` exactly. All workloads complete.

At four workers and rate 128:

Workload / lock | Acquisitions | Failed CAS | Polls | Timer samples | Mean wait ns | Mean hold ns
--- | ---: | ---: | ---: | ---: | ---: | ---:
Fanout / state | 200,004 | 391,631 | 185,439,819 | 1,638 | 686.85 | 87.00
Spawnwarm / state | 300,086 | 118,304 | 50,863,607 | 2,500 | 145.43 | 90.86
Spawnwarm / arena | 3,126 | 1 | 67,900 | 43 | 66.70 | 738.26

These identify continuing lifecycle-lock contention. Explicit `detach` removes
local scope bookkeeping; it does not itself acquire this state lock. Additional
state traffic in spawnwarm is consistent with its parked-task lifecycle work.
Do not infer that fusing spawn/detach would remove a lifecycle acquisition.

This is one diagnostic run per cell, not an ordinary timing comparison. The
hooks alter calls, register pressure, frames, scheduling and allocation. Clock
quantisation is improved but short durations can still round to zero; means
include clock/lookup overhead and pre-emption. Native queue and object-local
locks remain outside the sampler. No median/p95 throughput, memory, migration
or before/after arena-lock speedup is claimed from these runs. Historical
microsecond-clock cohorts remain separate.

`evidence.tar.gz` preserves raw reports and stdout, build logs, caller/native
inputs, accounting controls, hashes and validation markers. Large binaries,
full library copies and caches are omitted. `clock.txt` and `summary.tsv` are
also directly available. `SHA256SUMS` covers the record. Ordinary acceptance
measurements for arena batching remain in its earlier checkpoint.
