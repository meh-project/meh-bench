# Established coroutine resume fast path

Retain the single runtime experiment. Single-worker ping-pong improves **8.6%
and 8.8%** in two sets of eleven alternating pairs, exceeding the preselected
5% threshold. No measured candidate median, p95 or peak-RSS regression exceeds
5%. No compiler implementation or installed toolchain changes are included.

`coroWorkerRun` now checks the execution sidecar, stack and Started flag before
staging startup arguments. Missing sidecars/stacks and unstarted descriptors
use the unchanged `coroPrepareRun` signature and implementation. Established
resumes retain its root reset, then continue through the existing trace and
context bridge. Diagnostics, TLS, race hooks, switching, allocation failure,
recycling, cancellation and stack checks retain their ordering and behaviour.

## Measurements

All compilation and correctness verification finished before timing. Both
sets use unchanged workloads, balanced optimisation, static runtime/stdlib,
default arenas and dynamic workers. The same verified compiler builds every
variant. LLVM controls use the unmodified runtime and are freshly compiled.
`spawnlocal` deliberately disables additional workers even when MEHPROCS=10.
Each set contains 264 executions: four workloads, two worker settings, eleven
repeats and three variants. Order alternates control/candidate/LLVM and its
reverse. No samples are discarded; nearest-rank p95 at eleven samples is the
maximum. Inherited optional runtime controls and workload sizes are cleared.

Second-set medians, milliseconds:

| Workload | MEHPROCS | Native control | Candidate | Change | LLVM control |
| --- | ---: | ---: | ---: | ---: | ---: |
| pingpong | 1 | 280.209 | 255.642 | -8.77% | 186.058 |
| select | 1 | 80.261 | 78.773 | -1.85% | 92.501 |
| fanout | 1 | 29.868 | 30.287 | +1.40% | 19.271 |
| spawnlocal | 1 | 74.878 | 73.038 | -2.46% | 60.044 |
| pingpong | 10 | 350.363 | 337.497 | -3.67% | 229.601 |
| select | 10 | 101.413 | 97.884 | -3.48% | 106.031 |
| fanout | 10 | 104.012 | 103.513 | -0.48% | 101.008 |
| spawnlocal | 10 | 86.485 | 87.062 | +0.67% | 68.685 |

Across both sets, the largest median regression is 1.40%, the largest p95
regression 2.94%, and the largest peak-RSS increase 0.90% (16 KiB). Dense local
spawn peaks at 222,576,640 bytes on both native variants. Ten-worker ping-pong
improves 3.7% in both sets; select improves at both worker settings. Fanout and
local-spawn differences are small/mixed. The first set retains cold-execution
outliers on both sides. Detailed medians, p95 and peak RSS are in
[first/summary.tsv](first/summary.tsv), [second/summary.tsv](second/summary.tsv)
and [comparison.tsv](comparison.tsv); the adjacent samples files retain every
measurement.

This is a focused improvement, not complete recovery: candidate single-worker
ping-pong remains about 37% slower than fresh LLVM. Full eight-workload
acceptance at 1/2/4/10 workers and isolated shared-provider acceptance remain
outstanding. LLVM is the first performance checkpoint; Go follows.

## Generated code and CPU profile

[Disassembly](candidate-worker.dis) confirms short-circuit null checks before
dependent loads and a direct branch from Started to the root reset/context
bridge. Argument staging, bootstrap lookup, `coroPrepareRun`, stack-top
calculation and `coroPrepareStart` are bypassed on that path. The complete
worker function grows from 113 to 125 instructions and its frame from 144 to
160 bytes; its growth reservation increases accordingly. General incoming
stack-argument/frame optimisation remains deferred. See [codegen.txt](codegen.txt).

Five alternating profile pairs use the same measured native executables,
MEHPROCS=1 and macOS `sample` at 1 ms. `coroPrepareRun` appears in 20 of 311
control thread samples and zero of 266 candidate samples; `coroPrepareStart`
appears in three control samples and zero candidate samples. One initial
control invocation exits before any samples are collected; its empty report
is retained. These small, unequal samples support the removed preparation
path, not a precise CPU-cost estimate. Reports and counts are in
[profiles](profiles/summary.tsv). Profiling follows timing and does not alter
the timing samples. Sandbox profiling was denied; elevated execution succeeded.

## Verification and provenance

All seven existing suites pass for native control, native candidate, LLVM
control and LLVM candidate: state transitions, complete arena/reuse stress,
stack migration, frame-root homes, scoped-owner cancellation, scoped-close
broadcast and unbuffered direct select. This includes debug/unoptimised/
aggressive coverage, private and constrained arenas, deep migration and the
existing worker-count variations. Six additional separately built negative
waitgroup runs abort with the expected runtime diagnostics within their
15-second execution bound. No new production tests are added.

The existing harness mixed short execution timeouts with fresh compilation.
Isolated copies allow 180 seconds for compile-and-run commands; fixture
contents are unchanged. The initial LLVM state run hit its 15-second outer
timeout. `run` also required a pre-created `build/run` directory, now confined
to the isolated test working directory. Control state coverage was repeated
after that correction. Initial failures and successful checks are retained in
[verification](verification.txt). The initial build rejected MEH_BACKEND=native;
automatic native selection (empty MEH_BACKEND) was used thereafter.

Control source commit: `e72df178`. The compiler is the verified third native
fixpoint generation, SHA-256
`fb0d929f83cde50d8182fc491dc08884bd4e137dc2d0f914eb608bdd5a8436bd`.
Its normalised second/third hash is
`ebef4164b6295468d0e54fb7eff879ce130ec0664eb2984b4b580fd0bcca5093`.
Compiler sources and unchanged runtime sources match that verified snapshot.
Frozen standard-library trees differ only in `runtime/coro.meh`; the exact
change is [candidate.patch](candidate.patch). Native runtime archives were
rebuilt in fresh caches; LLVM integrates runtime objects into its executables.
Binary, provider and source hashes match before and after timing, and binaries
also match after profiling.

`SOURCE` denotes the checkout; `EVIDENCE` denotes its ignored
`.bench-work/coro-resume-fastpath` directory. It retains isolated sources,
binaries, verbose build logs and raw execution stdout/stderr. This directory
retains normalised commands, hashes, summaries, disassembly and profile/test
reports; [raw-logs.sha256](raw-logs.sha256) identifies the original logs.
[Definitions](definitions/build.sh) retain the build, complete verification,
measurement and profiling scripts. The final verification script runs all four
variants; the original execution resumed completed suites after harness fixes.
No binaries or archives are checked in, and the user's installation is untouched.

The separate [scheduler register audit](register-audit.md) identifies native
stack and precise-call-effect opportunities, including shared callers,
implicit growth, callbacks and relocation. Compiler implementation, its
correctness tests and self-hosting verification remain separate follow-up work.

A subsequent [ordinary-enqueue wrapper trial](../enqueue-fastpath-2026-11-02/README.md)
did not meet the performance threshold and was reverted. The established-resume
fast path remains the verified runtime checkpoint.
