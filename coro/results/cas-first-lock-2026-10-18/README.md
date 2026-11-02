# Reject an initial CAS before metadata-lock polling

The private candidate tries the atomic acquisition before polling, then polls
only after a failed attempt. This removes a relaxed load on the uncontended
entry path, while retaining acquire/release ordering, guards and layouts.
It is **not retained**: a confirmed channel regression outweighs the modest
multiworker improvements. Production remains at the preceding lock policy.

Apple M1 Max, Darwin/arm64. Both variants use the verified global-isolation
compiler, identical current workload sources, one private stdlib path,
full static runtime/library, balanced optimisation and NEON pipeline. Only
the private `coro_lock.meh` differs. Ordinary timings do not overlap agent
builds, profiling or diagnostic counters. Dynamic worker counts are 1/2/4/10.

The eleven-pair pilot covers registered spawnwarm/fanout at 10K/100K tasks,
pingpong, select and both integer/float numerical families: 32 cells and 704
timed executions. All results, zero exit, empty stderr and timing/RSS fields
are validated. The following targeted confirmations use 51 alternating pairs:

| Workload | Workers | Baseline ms | Candidate ms | Change | Baseline p95 ms | Candidate p95 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Spawnwarm, 10K | 4 | 7.557 | 7.232 | -4.3% | 10.556 | 11.213 |
| Pingpong, 1M | 1 | 235.268 | 252.327 | +7.3% | 241.911 | 259.006 |

The initial 23.3% four-worker spawnwarm regression does not repeat. The
single-worker pingpong slowdown does repeat (pilot +7.9%). Two fifteen-pair
controls run the same executable under both nominal labels: median gaps are
+0.05% for baseline and -0.58% for candidate. Execution-order drift alone does
not explain the observed 7.3% difference. The precise cause is unattributed;
the disassembly also changes code layout, so this does not isolate atomic
traffic as the cause of channel performance.

Other pilot lifecycle medians change by -3.8% to +2.2%, apart from that initial
short spawnwarm cell. Multiworker pingpong improves by 2.5–2.8%; numerical
medians stay within 0.7%. These gains do not justify the confirmed regression.
Median peak RSS is 16 KiB lower for pingpong, but many lifecycle cells are
16 KiB higher and fanout varies with scheduling. There is no general memory
saving, and the pingpong saving comes with slower execution.

The record contains 968 timed executions and 72 validated warmups across the
pilot, confirmations and controls. No samples were discarded. Raw tables retain
nanoseconds and process peak bytes, plus nearest-rank p95 and median/maximum
RSS. At 11/15 repeats p95 is the maximum; at 51 it is sample 49. Controls retain
the nominal labels in their table, with the actual executable specified above.

`evidence.tar.gz` retains exact drivers, build logs, source/compiler/program
identities, both lock sources and their static-runtime assembly. Recorded
compiler inputs and final program hashes match. After restoring the private
baseline lock, its full stdlib directory matches the checkout. This rejected
trial does not add protection/bootstrap gates, LLVM timings or Linux execution.
No installed toolchain, version, tag or frozen generation changed.
