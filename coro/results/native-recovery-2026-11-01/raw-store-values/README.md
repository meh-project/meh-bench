# Keep literal-offset stores off the scratch stack

The control is `2b2428fc` (`hardware`); `raw-values` extends the existing
literal-offset store path to bound integer literal constants, groups, unary
integer negation/complement and simple full-word integer conversions. These
expressions only write x0, preserving the address in x9. Calls, shadowed
conversions, mutable globals, unsupported expressions and TSan retain the
ordinary ordered spill path. No helper expansion or frame policy changes.

Both variants use identical runtime/workload sources, balanced optimisation,
embedded providers, default arenas and dynamic workers. All compilation and
verification finished before timing. Two complete runs of fifteen alternating
pairs give these confirmation medians (milliseconds):

| Workload | Workers | Control | Candidate |
| --- | ---: | ---: | ---: |
| fanout | 1 | 31.229 | 31.081 |
| spawnlocal | 1 | 75.116 | 74.743 |
| pingpong | 1 | 315.891 | 319.427 |
| fanout | 10 | 106.834 | 103.659 |
| spawnlocal | 10 | 88.146 | 87.170 |
| pingpong | 10 | 423.657 | 424.139 |

The roughly 3% ten-worker fanout gain repeats; other changes are small,
including a roughly 1% single-worker pingpong penalty. RSS is essentially
unchanged. Initial new-binary outliers remain in the initial samples and p95.
These results do **not** establish full coroutine latency recovery.

`coroDescriptorPrepare` decreases from 236 to 222 instructions and from 97 to
77 load/store instructions, retaining its 80-byte frame. `coroPreparePark`
decreases from 124 to 105 instructions and its frame from 96 to 80 bytes.
The callback-containing `chanSendOwned` retains its 384-byte frame and layout.

The structured machine corpus and independent Apple/LLVM assembler and C
execution controls pass. Focused unit cases cover bindings, nonliteral and
floating initialisers, local/function cast shadowing and unsupported casts.
Native/LLVM raw-width execution checks cover named values, negative casts,
complement, volatile stores, and address/value side-effect order through a
shadowed callable. Object inspection checks the immediate store. Scalar helper
tests pass all four pipelines, expansion limits, debug/profiling/sanitiser
fallbacks and coroutines. Full final runtime/provider and self-host gates remain
required after compiler changes finish.

[inputs.sha256](inputs.sha256), [providers.sha256](providers.sha256) and binary
manifests identify the measured inputs. Build commands follow the
[zero-branch phase](../zero-branches/README.md), substituting `raw-values`.
Its runner was invoked with `hardware raw-values` after all builds/tests.
Raw samples, median/p95/maximum RSS summaries and closing binary checks are
retained here; logs, disassembly and executables remain under the ignored
`.bench-work/coro-native-recovery/raw-values-*` paths.
