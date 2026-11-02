# Inline small scalar expressions in coroutine programmes

Retained: remove the programme-wide coroutine exclusion from the existing
bounded scalar inliner. The same-file, single-return, sixteen-node expression
subset and eight signed-int64 parameter limit remain. Arguments must still be
local names or literals. Managed values, calls within the expression, local
declarations, indirect/generic calls and side-effecting arguments retain their
existing paths. Debug, profiling, UBSan and TSan builds retain calls.

These expressions cannot suspend or own managed storage. The existing
scratch-free expression restriction still bounds caller frame use; caller
stack-growth checks, cancellation records and register reservations remain.
The optimisation also propagates a literal divisor into existing constant
division lowering. Runtime, ABI and scheduler policy are unchanged.
Complete kernel disassembly confirms the helper call is removed from the
loop and replaced by the existing multiply-based constant-divisor sequence.

## Current-source confirmation

Apple M1 Max, Darwin/arm64, balanced optimisation, NEON, full static runtime
and standard library. A preserved compiler from the global-isolation gate
builds baseline; the newly verified native fixpoint third generation builds
candidate. Both use identical current fixture/library paths and flags.
The preserved compiler's 234 recorded compiler inputs match the starting
checkout. The implementation changes only the coroutine exclusion.

Four joined tasks each perform eight million bounded recurrence steps with
a small helper. Independent Go calculation gives final state 21664 per task,
total 86656. The task result is validated on every run. The helper remains
visible in the source; this measures generated numerical work within a
coroutine programme, not scheduler lifecycle throughput.

Fifteen alternating pairs per configured dynamic worker count, after all
agent builds and tests finish. Times are medians in milliseconds; peak RSS
is the median whole-process value in KiB:

| Workers | Baseline | Candidate | Time reduction | Peak RSS, both |
| --- | ---: | ---: | ---: | ---: |
| 1 | 194.478 | 134.764 | 30.7% | 1,744 |
| 2 | 147.828 | 101.660 | 31.2% | 1,776 |
| 4 | 147.421 | 101.697 | 31.0% | 1,808 |
| 10 | 147.333 | 102.134 | 30.7% | 1,936 |

An earlier fifty-one-pair private-fixture confirmation measures 30.9–31.3%
lower medians, with lower p95 at every worker count. Its 16 KiB RSS difference
does not repeat in the final-source cohort, whose medians are equal. No memory
saving is claimed. Each process has only four numerical tasks; configured
worker counts do not establish that every worker executes useful work.

## Controls and verification

The eleven-pair pilot covers 36 cells: the numerical target, registered
spawnwarm/fanout at 10K/100K tasks, pingpong, select and both existing numerical
families, across 1/2/4/10 workers. Five control programmes have identical
normalised baseline/candidate binaries, both before and after the native
fixpoint. Their measured median differences range from -18.8% to +2.5%; these
are retained observations of unchanged code, not attributed speedups.
The compression, memory-decode and streaming-decode benchmark binaries also
match between compilers, preserving the preceding codec changes.

The three timing cohorts retain 1,320 timed executions and 88 validated
warmups, with zero exit and empty ordinary stderr. No profiling or diagnostic
counters overlap timings. Raw tables retain nanoseconds and peak RSS bytes,
median/p95 and maximum RSS. No samples are discarded. Nearest-rank p95 is the
maximum at 11/15 repeats and sample 49 at 51. Different runtime-wrapper cache
paths are visible between cohorts; binary identity is asserted within matched
pairs, not across those cache directories.

The permanent regression reuses the ordinary scalar-inlining edge cases in
a real coroutine. Stack, locals, NEON and LLVM builds pass at 1/2/4/10 workers
with arena/private stacks and zero managed leaks: 32 combinations. Object
checks require removed helper calls, retained checked division and exact
fallback callees for side effects, unsigned/narrow parameters, multi-statement
and conditional helpers and nine-argument calls. Debug, profiling, UBSan and
TSan objects retain the original calls. Native/LLVM callee and caller zero
divisors preserve their source-labelled traps. The existing scalar-inlining
runner now invokes this regression and passes with the final compiler.

The existing coroutine leaf-allocation suite passes all 32 pipeline/worker/
arena combinations, and the argument suite passes its 69 argument, FP,
cancellation, reuse, stack and trace runs with zero leaks. A fresh native
three-generation compiler fixpoint passes; full compiler/library source
guards match before and after. Normalised second/third compiler SHA-256:
`1392a67c101407f46500ee6a503ebe775da4507387e62bba91681a5fd634ac90`.

`evidence.tar.gz` preserves exact drivers, fixture snapshots, compiler/program
identities, assembly, build/regression logs and source guards. It retains an
initial inspection failure that expected a relocation for a locally resolved
call; corrected checks inspect named branches as well as relocations. Kernel
inspection additionally retains local loop labels when extracting the function
and uses explicit static-library settings for the standalone compiler. Binaries,
full source copies and caches are omitted. The unrelated assembler commit
`ed44d260` landed during this work and is preserved. No frozen generation,
installed toolchain, version or tag changed. No Linux or LLVM timing claim
is added by this phase.
