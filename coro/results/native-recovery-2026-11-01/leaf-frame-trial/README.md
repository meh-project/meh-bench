# Rejected caller-only leaf frame trial

The `hardware` control is commit `2b2428fc`. The uncommitted `leaf` trial
allocated eligible integer runtime homes solely in unused caller registers
(1–8 and 11–17), then omitted the FP/LR chain record for proved leaf bodies.
Growth checks remained, including the headroom check for zero-byte frames.
Debug/profiling, managed, exposed-address and unsupported frames kept their
representation. The `leaf11` variant restricted the caller bank to 11–17.

The native machine corpus and independent assembler/C controls passed, as did
the native/LLVM noop fixture, debug/profiling fallbacks, all 69 coroutine
argument/FP/cancellation/reuse/stack/trace cases, arena stress and stack
migration with debug, unoptimised and aggressive builds.

The trial is **not retained**. Fifteen alternating pairs, repeated after the
initial run, showed these confirmation medians (milliseconds):

| Workload | Workers | Control | Leaf |
| --- | ---: | ---: | ---: |
| fanout | 1 | 31.374 | 30.213 |
| spawnlocal | 1 | 75.720 | 74.381 |
| pingpong | 1 | 316.230 | 314.306 |
| fanout | 10 | 105.766 | 110.532 |
| spawnlocal | 10 | 89.754 | 86.263 |
| pingpong | 10 | 423.270 | 418.770 |

The initial ten-worker fanout penalty was 5.4%; confirmation was 4.5%.
Restricting the register bank still gave a 4.7% penalty (106.238 vs 111.210 ms).
The small gains elsewhere do not justify increasing the remaining fanout gap.
This identifies an undesirable trade-off; it does not establish the precise
contention or code-layout mechanism behind the penalty.

All binaries were built before timing, using identical runtime/workload
sources, balanced optimisation, embedded providers, default arenas and dynamic
workers. No compilation or other verification overlapped timing. Initial,
confirmation and narrow-bank samples, median/p95/maximum RSS summaries and
binary hashes are retained here. No observations were removed.

Build commands follow the [zero-branch phase](../zero-branches/README.md),
substituting `leaf` or `leaf11`. Its paired runner was invoked with `hardware`
as the control and a fresh destination after each build/verification phase.
The ignored `.bench-work/coro-native-recovery/` directory retains executables,
build/test logs, stdout/stderr, disassembly and `leaf-prototype.patch` against
`2b2428fc`. [inputs.sha256](inputs.sha256) records compiler/provider hashes,
the rejected patch and the narrow-bank source manifest.
