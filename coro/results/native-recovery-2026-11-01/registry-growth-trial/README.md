# Isolated registry growth trial

A long-run native CPU sample highlighted `regGrow`. An isolated standard
library copy initialised only newly added registry rows, used the existing
`meh_memzero_bytes` helper for four zero-filled tails, and used the existing
`meh_memmove_bytes` helper for seven old prefixes. The three -1-filled tails
retained their word loop. No runtime ABI, table layout, locking or capacity
policy changed. Production sources were not changed.

The existing registry-growth fixture passed native/LLVM at 1/2/4/10 workers
with zero leaks. It keeps parked tasks and joiners alive during growth, then
checks cancellation, completed IDs and unassigned IDs. An initial auto-runtime
test completed correctly but lacked the expected leak report; rebuilding with
the full diagnostic runtime supplied that report.

The same `setup2` compiler built the control against the production library
and `registry` against the isolated copy. Two complete runs of fifteen
alternating pairs gave these confirmation medians (milliseconds):

| Workload | Workers | Control | Trial |
| --- | ---: | ---: | ---: |
| fanout | 1 | 30.739 | 31.214 |
| spawnlocal | 1 | 74.483 | 75.243 |
| pingpong | 1 | 310.204 | 311.204 |
| fanout | 10 | 103.492 | 104.417 |
| spawnlocal | 10 | 87.864 | 88.487 |
| pingpong | 10 | 417.446 | 416.184 |

There is no ordinary-workload gain. This trial is **not retained**. A large
stress profile is insufficient evidence for changing the ordinary paths.
The whole-code byte comparison/copy/clear audit remains queued after recovery.

Fresh LLVM controls use the identical isolated library and workload sources,
compiler, balanced optimisation and embedded linkage. At one worker the
native/LLVM medians are 31.136/18.966 ms for fanout, 74.564/56.037 ms for local
spawning and 311.267/179.475 ms for pingpong. At ten workers they are
104.312/105.389, 86.898/64.646 and 416.524/221.040 ms. The remaining latency
gaps are substantial; this is not recovery acceptance.

All builds/tests finished before timing. Default arenas, dynamic workers and
ordinary workload definitions were unchanged. All samples, p95, maximum RSS,
closing binary hashes and compiler/source/provider hashes are retained here.
Commands follow the [zero-branch phase](../zero-branches/README.md), using
`setup2-candidate`, `registry-stdlib`, `registry-cache` or `registry-llvm-cache`,
and `MEH_BACKEND=llvm` for the LLVM controls. The paired runner compared
`setup2 registry`, then `registry-llvm registry`, with fresh destinations.
Ignored `registry-*` paths retain executables, library sources and logs;
`registry-growth-prototype.patch` records the source delta against `6dac819f`.
The long-run CPU samples are diagnostic and are not included as timing data.
