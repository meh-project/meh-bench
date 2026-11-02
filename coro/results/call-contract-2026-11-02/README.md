# Call-aware scratch-copy cleanup

Retain this bounded Darwin ARM64 compiler cleanup under the revised criterion
allowing small positive changes. It removes 28 instructions across 20 runtime
functions and passes correctness and self-hosting checks. It does **not**
demonstrate a repeatable ping-pong speed-up: one-worker median latency improves
0.10% in the first set and regresses 0.17% in the second. The original requirement
of at least 5% improvement in both sets was not met. After seeing these results,
the user authorised retaining positive cleanups despite little timing change.

Baseline: `28135601`. Implementation: `583190aa`. Runtime sources, including
the established-resume fast path, and the installed toolchain remain untouched.

## Compiler change

Resolved ordinary function bodies in the same compilation unit provide an
optional register-read contract to the existing CFG dead-copy pass. Exact
unique direct `BL` bindings with no addend or subtraction may omit x9–x17 from
implicit reads. Arguments, x8 and x18–x30 remain observable. Calls define no
registers in this analysis, so scratch uses after a call still propagate back.
The original conservative entry point remains available.

Externs/imported providers, unsafe/naked bodies, assembly entries, synthesised
adapters and ambiguous symbols remain ineligible. Eligibility does not depend
on symbol prefixes. The existing runtime cleanup gate and protected-mode
exclusions remain; allocation, memory barriers, stack forwarding, frame layout,
roots, ownership, suspension and leaf expansion are unchanged.

`coroWorkerLoop` loses five instructions and `coroPrepareRun` loses one.
[codegen.tsv](codegen.tsv) records all changed instruction counts; adjacent
focused disassemblies and [candidate.patch](candidate.patch) retain the detail.
Static instruction reduction is the demonstrated benefit, not lower latency.

## Measurements

All twelve executables were rebuilt with isolated providers, identical frozen
runtime/stdlib and unchanged workloads, balanced optimisation, static linkage,
default arenas and dynamic workers. Each set contains eleven alternating
control/candidate/LLVM orders at MEHPROCS=1 and 10: 264 executions per set.
All compilation and correctness validation finished before measurement.
`spawnlocal` itself disables extra workers at both settings. No samples were
excluded.

Candidate median change relative to control (negative is faster):

| Workload | Workers | First set | Second set |
| --- | ---: | ---: | ---: |
| pingpong | 1 | -0.10% | +0.17% |
| select | 1 | +0.33% | -0.18% |
| fanout | 1 | -1.06% | -1.70% |
| spawnlocal | 1 | -0.25% | -0.93% |
| pingpong | 10 | +0.28% | +1.35% |
| select | 10 | +0.96% | +0.77% |
| fanout | 10 | -0.54% | +0.80% |
| spawnlocal | 10 | -0.54% | -2.81% |

Single-worker ping-pong medians are 257.171 → 256.912 ms and
254.900 → 255.329 ms. Fresh LLVM controls are 181.643 and 180.099 ms.
[first](first/summary.tsv), [second](second/summary.tsv) and
[comparison.tsv](comparison.tsv) include medians, nearest-rank p95 and peak RSS;
raw samples are adjacent. With eleven samples, nearest-rank p95 is the maximum.

Initial p95 regressions above 5% affected one-worker fanout/local spawn and
ten-worker fanout/ping-pong. An additional 21 alternating pairs for each affected
configuration resolve them: p95 changes are -3.39%, -1.01%, -0.73% and -2.55%.
No follow-up median or RSS regression exceeds 5%; the largest follow-up RSS
increase is 3.17% for ten-worker fanout. See
[regression-comparison.tsv](regression-comparison.tsv) and
[complete follow-up samples](regressions/samples.tsv).

## Verification and profiling

- Complete typed-machine corpus with native/LLVM producers, independent
  Apple/LLVM assemblers and C execution. New cases cover call scratch reads,
  argument/x8 and preserved registers, later uses, branches, loops, partial
  writes, addresses, source immutability and conservative fallback.
- Native/LLVM compiler metadata harness exercises actual provider rebinding,
  imported and assembly declarations, excluded bodies and ambiguous symbols.
- Native/LLVM arena stress, deep migration, frame roots, cancellation, broadcast,
  select and state transitions pass. All 69 argument/FP/cancellation/reuse/
  stack/trace runs pass with zero leaks. Protected modes, context ABI, stack
  growth and relocation boundary/signed-delta checks pass.
- Three frozen compiler generations pass. Normalised second/third SHA-256 is
  `42a3db8b3e73e426e0361aea4c58faba6ad6450bbd79164200483a8cfa152ff3`.
  Candidate third-generation raw SHA-256 is
  `68091e96379bfd4f7369ab550942e4e0d5317fb8ba5b8f20104c8742c67013de`.
- Source/compiler/provider/binary hashes match before/after timing and after
  profiling. Compilation and execution bounds are separate, including the
  test harness's execution timeout.

Focused CPU sampling was repeated after measurement. macOS initially blocked
sandboxed process inspection; the same profiler then ran with approved access.
The first control capture contained no stacks, so it is retained and an extra
pair was collected. Five control and six candidate captures contain 33–69
thread samples each. Short captures show channel/parking/scheduling work and
no `coroPrepareRun`/`coroPrepareStart` stacks; they do not establish a causal
latency improvement. Raw captures and [sample counts](profile-summary.tsv) are
retained. The remaining native/LLVM gap is substantial.

`SOURCE` denotes the checkout and `EVIDENCE` its ignored
`.bench-work/coro-call-contract` directory, which retains frozen sources,
compilers, providers, executables and original logs. Definitions, source and
binary hashes, validation output and original-log hashes are archived here;
no binaries or archives are committed. Initial fixture/driver corrections are
recorded in [provenance.txt](provenance.txt).

## Follow-up techniques

The [frame and optimisation audit](frame-audit.md) identifies existing spill
reuse, the missing per-definition dead-store opportunity, repeated Boolean
normalisation in `coroWorkerLoop`, and the proof needed for scalar live-range
splitting or argument-staging elimination. Start the next bounded experiment
from the verified candidate. Call register reads do not prove stack-slot reuse.
General incoming stack arguments, native-stack allocation, runtime arena
changes and full recovery acceptance remain outside this trial.
