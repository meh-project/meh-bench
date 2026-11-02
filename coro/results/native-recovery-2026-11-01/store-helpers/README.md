# Scalar store wrapper trial

This is a focused diagnostic, not full coroutine acceptance. The control compiler
is the `c50e0268` checkpoint. Both variants use identical current runtime and
workload sources, including removal of the redundant trailing scope-group read
in `coroScopeFrameSet`. The candidate additionally expands supported scalar
store wrappers, with optional early-return guards.

All six binaries were compiled before timing, with balanced optimisation,
embedded providers, default arenas and dynamic worker selection. Fifteen
alternating pairs ran each unchanged workload at one worker after all other
compilation finished. Binary hashes also match at closing.

| Workload | Control median (ms) | Candidate median (ms) |
| --- | ---: | ---: |
| fanout | 38.797 | 38.046 |
| spawnlocal | 85.128 | 85.809 |
| pingpong | 357.595 | 355.015 |

The fanout change is about 2%; the other two are within 1%. This does not resolve
the remaining checkpoint latency gaps. Every observation and peak RSS is in
[samples.tsv](samples.tsv). [inputs.sha256](inputs.sha256) identifies both
compilers, providers and changed sources; [binaries.sha256](binaries.sha256)
identifies all timed executables.

The expanded existing helper fixture passes stack, locals, neon and LLVM
pipelines, protected debug/profile/sanitizer modes, and coroutine execution at
one and four workers. It verifies guarded pointer writes, truncated 8/16/32-bit
stores, side-effect arguments, caller-side builtin shadowing, volatile and narrow
fallbacks, and managed argument ownership/destruction.

Reproduce with the same `build ... --stdlib "$CHECKOUT/stdlib" --static-runtime
--static-stdlib -Obalanced --strip never --force` flags for each preserved
compiler and workload; set `MEHPROCS=1` for timing. Retained build logs,
stdout/stderr per observation and closing checks are under
`.bench-work/coro-native-recovery/store-paired/` and the `store-*` files in its
parent directory. The ordinary workload sizes and runner defaults are unchanged.
