# Inline bounded scalar runtime helpers

Compiler change `030a2be3` builds an alternate caller-register allocation for
eligible scalar runtime bodies. Only bodies of at most 96 instructions with
internal direct branches, standard returns and no stack, SIMD, platform,
preserved-register or unknown effects may be copied into callers. Calls remain
out of line unless their complete bodies pass this proof. Three bounded rounds
admit nested leaves; each caller has a 192-item expansion budget.

Expansion follows the caller's ordinary allocation and ABI argument setup.
Clones have distinct labels and local return branches. Ordinary frames, growth
reservations and unwind records retain their existing representation. Managed
bindings, exposed addresses, unsupported instructions, debug/profiling and
sanitiser modes keep their existing paths. There is no runtime ABI change.

## Focused comparison

The control is `setup2` from `6dac819f`; the candidate is `inline-leaf`.
Two complete sets of fifteen alternating pairs use identical sources, balanced
optimisation, static providers, default arenas and dynamic workers. All builds
and other validation compilation finished before each timing set.

Confirmation medians, milliseconds:

| Workload | Workers | Control | Candidate |
| --- | ---: | ---: | ---: |
| fanout | 1 | 30.728 | 29.368 |
| spawnlocal | 1 | 74.754 | 70.509 |
| pingpong | 1 | 311.452 | 289.795 |
| fanout | 10 | 103.411 | 105.046 |
| spawnlocal | 10 | 87.297 | 82.542 |
| pingpong | 10 | 419.124 | 352.576 |

Local spawning improves about 5–6%, and pingpong about 7% at one worker and 16%
at ten. The small ten-worker fanout increase repeats at 1.6–2.8%, below 5%.
Dense-stack RSS is unchanged. Initial cold-execution outliers remain in the
[initial samples](initial-samples.tsv) and p95; the
[confirmation samples](samples.tsv) are separate.

## Full comparative checkpoint

The [matrix](matrix/summary.tsv) contains eleven alternating samples per
variant for all eight ordinary workloads at one, two, four and ten workers:
1,056 executions. The preserved original native compiler, current native
compiler and fresh LLVM control use the same frozen workload/runtime sources,
balanced optimisation, default arenas and dynamic workers. Compilation and
validation finished before timing. Opening and closing source, provider and
binary hashes match. No native median regresses by more than 5% against the
previous full `c50e0268` checkpoint.

Native/LLVM median milliseconds:

| Workload | 1 worker | 2 workers | 4 workers | 10 workers |
| --- | ---: | ---: | ---: | ---: |
| spawnwarm | 80.771 / 64.356 | 64.505 / 55.789 | 56.498 / 55.069 | 108.284 / 122.319 |
| fanout | 29.002 / 17.413 | 29.008 / 24.519 | 30.856 / 29.535 | 105.270 / 104.012 |
| mass | 65.024 / 55.970 | 72.244 / 60.008 | 71.879 / 59.488 | 72.448 / 59.838 |
| pingpong | 289.062 / 181.165 | 352.424 / 224.912 | 353.311 / 225.519 | 352.654 / 225.295 |
| select | 79.235 / 89.828 | 98.463 / 102.350 | 98.049 / 102.244 | 99.481 / 103.865 |
| depth | 0.237 / 0.224 | 0.294 / 0.278 | 0.307 / 0.292 | 0.307 / 0.299 |
| spawnburst | 64.658 / 41.079 | 71.106 / 45.848 | 70.759 / 45.696 | 71.005 / 46.239 |
| spawnlocal | 69.356 / 54.242 | 79.750 / 60.669 | 78.846 / 59.524 | 79.023 / 59.434 |

Mass RSS is 221.8–222.0 MB versus LLVM's 221.7–221.9 MB; spawnlocal is
222.6 MB versus 228.9 MB. The original native control uses about 1.70 GB.
Against the comparable October accepted results, spawnwarm's 80.771 ms at one
worker matches 80.459 ms; fanout's 29.002 ms remains above 20.878 ms.
Ten-worker fanout is within 3% of the accepted 102.330 ms.

**Latency recovery remains incomplete.** Single-worker fanout, dense spawning,
mass creation and pingpong retain substantial gaps to the accepted comparison
or fresh LLVM controls. Depth's small absolute differences also require care:
one/two-worker medians remain about 6% above LLVM. These results establish an
independent improvement, not completion of the recovery plan.

## Verification

- The typed machine corpus, Apple and LLVM assembler controls and C execution
  checks pass with native and LLVM producers. New cases exercise duplicate
  branch/return clones, high-bit operands, external-reference metadata and
  rejection of stack, SIMD, preserved/platform/link registers and unknown calls.
- Native/LLVM execution covers repeated atomic helper expansion, atomic
  contention, eight-word parameter forwarding and managed/debug/profile
  fallbacks. All 69 coroutine argument, FP, cancellation, reuse, private/small
  arena and trace runs pass with zero leaks.
- Complete arena stress, deep migration, context ABI, morestack and exact
  context-relocation controls pass. Cancellation pressure passes ordinary,
  address- and thread-sanitised native/LLVM builds at one/four workers.
- State transitions, scoped owner cancellation, close broadcast, unbuffered
  select, detached scopes and frame-root homes pass. Pipeline, partial,
  directory and concurrent runtime-cache suites pass.
- Three fresh compiler generations reach the same normalised second/third
  hash, recorded in [selfhost-normalised.sha256](selfhost-normalised.sha256).
  Source manifests match before and after rebuilding.
- The isolated installation builds all five tools and matching native shared
  providers. Installed sources match the frozen standard library.
  A fresh shared local-spawn programme loads both providers from that prefix.
- Shared worker state passes native/LLVM external, static and embedded builds
  in full/auto runtime modes at one/eight workers, with both old and candidate
  compilers. The independent C identity provider lacked the existing diagnostic
  symbol; `693b1066` repairs that fixture. Initial concurrent LLVM provider
  builds exceeded the controller's 180-second limit. Retained-cache LLVM
  continuations with a 600-second build limit pass all configurations; no
  production timeout changed.

The user's compiler/installation remains unchanged. The broad byte-loop audit
remains last in `TODO.md`.

## Reproduction and provenance

[Inputs](inputs.sha256), [focused binaries](binaries.sha256),
[focused providers](providers.sha256), [compiler/shared outputs](compilers-and-shared.sha256)
and [validation-log hashes](validation-logs.sha256) identify this phase.
Focused build commands follow the preceding
[parameter-forwarding phase](../parameter-forwarding/README.md), with `setup2`
as control and `inline-leaf` as candidate; each comparison has fifteen pairs.

The exact matrix [build commands](matrix/commands.sh), [build controller](matrix/build.sh),
[timing controller](matrix/measure.sh), [provenance](matrix/provenance.txt),
[source manifest](matrix/sources.sha256), [binaries](matrix/binaries.sha256),
[providers](matrix/providers.sha256) and [raw samples](matrix/samples.tsv)
are retained. `EVIDENCE` denotes `.bench-work/coro-native-recovery`;
`FROZEN_SOURCE` denotes its `inline-fixpoint-source` detached checkout at
`e1efe228` plus the compiler patch identified by the input hashes. The build
controller stops before timing; invoke the measurement controller with the
build directory, frozen source directory and a fresh timing directory.

Raw stdout/stderr, initial failures, build/test logs, binaries and archives
remain ignored under `inline-leaf-*`, `inline-matrix`, `inline-clean-samples`,
`inline-fixpoint` and `inline-prefix`. No binaries or archives are checked in.
