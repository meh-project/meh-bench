# Ordinary enqueue wrapper trial

Reject this bounded runtime-only experiment. Removing the ordinary enqueue
wrapper and its startup-only seed flag does **not** improve single-worker
ping-pong: it is 1.07% and 0.38% slower in two sets of eleven alternating
pairs. The preselected retention threshold was a repeatable improvement of
at least 5%. Production `coro.meh` is restored exactly to the control, retaining
the earlier [established-resume improvement](../resume-fastpath-2026-11-02/README.md).
No compiler changes or installed-toolchain changes were made.

The candidate moved the ordinary queue implementation into `coroEnqueue` and
kept seed-only global publication in `coroEnqueueSpawn`. It preserved trace
ordering, the absent-worker path and its ordinary-publication diagnostic,
seed-publication diagnostics, local ordering, sharing thresholds and wake
behaviour. [candidate.patch](candidate.patch) retains the rejected change.

Generated native code confirms that the wrapper call and seed argument/branch
are gone. The ordinary implementation keeps its 112-byte frame and loses the
additional 32-byte wrapper frame. The spawn function's own frame grows from
32 to 64 bytes. Stack checks remain. See [codegen.txt](codegen.txt) and the
adjacent control/candidate disassemblies. The reduced instruction/call count
is insufficient evidence of a system-level improvement; these measurements
do not establish the cause of the small mixed latency changes.

## Measurements

All twelve benchmark executables were freshly built with the same verified
compiler, unchanged workloads, balanced optimisation, static runtime/stdlib,
default arenas and dynamic workers. LLVM controls use the unmodified control
runtime. Benchmark builds and the initial native state-transition check
finished before timing. Each set contains eleven alternating
control/candidate/LLVM and LLVM/candidate/control orders for four workloads
at MEHPROCS=1 and 10: 264 executions per set. No samples are excluded.
`spawnlocal` itself disables extra workers at both settings.

Candidate median change relative to the current fast-path control:

| Workload | MEHPROCS | First set | Second set |
| --- | ---: | ---: | ---: |
| pingpong | 1 | +1.07% | +0.38% |
| select | 1 | +0.10% | -0.60% |
| fanout | 1 | -3.60% | +0.98% |
| spawnlocal | 1 | -1.34% | +0.32% |
| pingpong | 10 | -0.71% | -0.02% |
| select | 10 | -0.84% | -0.59% |
| fanout | 10 | -2.10% | -0.96% |
| spawnlocal | 10 | +0.05% | -2.55% |

Single-worker ping-pong medians are 255.080 -> 257.810 ms and
254.131 -> 255.105 ms. Fresh LLVM controls are 185.564 and 180.864 ms, so the
retained native control still has a substantial latency gap to investigate.

First-set single-worker p95 increases by 13.12% for local spawn and 9.40% for
select; those increases are 4.99% and 0.02% in the second set. At eleven
samples, nearest-rank p95 is the maximum. Maximum RSS increases by at most
3.51%, on first-set ten-worker fanout; the second-set increase there is 0.16%.
All results, including cold-execution outliers, remain in
[first/summary.tsv](first/summary.tsv), [second/summary.tsv](second/summary.tsv),
[comparison.tsv](comparison.tsv) and their adjacent raw sample tables.
The candidate already fails the performance gate; no further timing variants
or outlier investigations were used to try to rescue it.

## Verification and provenance

The candidate passes existing native state-transition coverage. Broader
candidate correctness validation and repeat CPU profiling were intentionally
conditional on clearing the performance gate and were not run. This is not
an accepted runtime change. The control standard library matches the previous
experiment's verified candidate byte for byte; its native/LLVM arena, reuse,
migration, frame-root, cancellation and select evidence remains applicable.
The restored production file has no diff from HEAD.

Control commit: `b62c84dc`. Compiler: the same verified native fixpoint third
generation used for the established-resume experiment, SHA-256
`fb0d929f83cde50d8182fc491dc08884bd4e137dc2d0f914eb608bdd5a8436bd`.
Source, binary and native-provider hashes match before and after timing.
Runtime providers were rebuilt in separate fresh caches; LLVM embeds its
runtime objects in each executable. The installation is untouched.

`SOURCE` denotes the checkout and `EVIDENCE` its ignored
`.bench-work/coro-enqueue-fastpath` directory. That directory retains isolated
sources, executables, verbose build logs and execution stdout/stderr.
This report retains normalised commands, input/output hashes, both complete
sample sets, generated code, the patch and the initial test result.
[raw-logs.sha256](raw-logs.sha256) records the original log hashes;
[definitions](definitions/build.sh) contains the scripts used. No binaries
or archives are checked in.

Further work should start from the existing
[register-allocation audit](../resume-fastpath-2026-11-02/register-audit.md),
with a separate proof for native-stack entries or precise call effects,
compiler correctness tests and self-hosting verification. General incoming
stack-argument optimisation and full recovery acceptance remain deferred.
