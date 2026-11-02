# Rejected direct atomic operand trial

The control is `c15da3ae` (`raw-values`). The uncommitted `atomic-values`
trial evaluated simple atomic-add deltas and compare-exchange operands
directly into the existing hardware operand registers, bypassing scratch
stores/reloads. Calling operands and TSan retained the ordinary path. The
exclusive loops, acquire/release instructions, mismatch CLREX and result
extension were unchanged.

Native/LLVM execution at one and four workers passed signed/high-bit result,
mismatch, calling-operand ordering and concurrent 32/64-bit increment checks.
All 69 argument/FP/cancellation/reuse/stack/trace cases passed with zero leaks.
The first fixture build lacked unsafe blocks; those diagnostics are retained.
The corrected fixture passes. Stack-pipeline object inspection confirmed only
three parameter stores remained in the simple compare-exchange body.

However, the packed runtime already rematerialises many spilled constants.
`coroLockRelease` retained its 32-byte frame and grew from 69 to 70 instructions:
direct expression temporaries were less efficient than the original constant
homes. Fifteen alternating pairs gave these medians (milliseconds):

| Workload | Workers | Control | Trial |
| --- | ---: | ---: | ---: |
| fanout | 1 | 31.164 | 31.157 |
| spawnlocal | 1 | 74.597 | 75.356 |
| pingpong | 1 | 319.514 | 312.991 |
| fanout | 10 | 103.279 | 111.727 |
| spawnlocal | 10 | 87.762 | 87.901 |
| pingpong | 10 | 422.727 | 423.857 |

The 8.2% ten-worker fanout regression makes this trial unsuitable. It was
reverted; its functional controls were retained and independently passed
with the unchanged control compiler. The exact mechanism behind the fanout
penalty is not established. A source-level spill reduction alone is not
evidence of better final instructions or latency.

A second complete set of fifteen alternating pairs confirms the penalty:
ten-worker fanout is 104.572 vs 113.433 ms (8.5%). Its complete samples,
summaries and closing hashes are retained with the `confirmation-` prefix.

Both variants use identical runtime/workload sources, balanced optimisation,
embedded providers, default arenas and dynamic workers. Compilation and all
other verification finished before timing. All samples, p95, maximum RSS and
closing binary hashes are retained. Build/timing commands follow the
[zero-branch phase](../zero-branches/README.md), substituting `atomic-values`
and using `raw-values` as control. Compiler/source/provider hashes are included;
the ignored `.bench-work/coro-native-recovery/` directory retains executables,
logs, disassembly and `atomic-values-prototype.patch` against `c15da3ae`.
