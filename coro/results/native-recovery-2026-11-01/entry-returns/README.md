# Return before allocating scalar helper frames

This focused comparison uses the `10297bbf` compiler as `logic` and the
subsequent early-return change as `entry`. Eligible scalar runtime helpers
perform up to two leading return tests before allocating a frame. Tests can
read an incoming full-word integer register or a plain Boolean global; a
policy getter must reduce to such an atom without an emitted call. Incoming
argument registers are preserved. Every path that allocates a frame keeps its
original stack-growth check. Ownership-bearing frames and debug, profiling,
sanitizer and conservative pipelines retain their previous representation.

Both variants use identical current runtime and workload sources, balanced
optimisation, embedded providers, default arenas and dynamic workers. All
compilation and verification finished before each timing run. Fifteen
alternating pairs use unchanged workload sizes at one and ten workers.
Confirmation medians are:

| Workload | Workers | Previous (ms) | Candidate (ms) |
| --- | ---: | ---: | ---: |
| fanout | 1 | 34.156 | 33.988 |
| spawnlocal | 1 | 80.274 | 79.618 |
| pingpong | 1 | 342.447 | 334.164 |
| fanout | 10 | 107.614 | 104.347 |
| spawnlocal | 10 | 93.006 | 91.159 |
| pingpong | 10 | 434.611 | 430.692 |

The first run similarly improves single-worker pingpong by about 2.5%, with
fanout and local spawning largely unchanged. Dense-stack RSS remains unchanged.
Complete initial and confirmation samples, medians, p95 and maximum peak RSS
are retained. The initial candidate binaries again have slow first executions.
Confirmation also contains large ten-worker fanout tail observations on both
sides; no observations have been removed. These limited comparisons do **not**
establish complete recovery or final acceptance.

Verification passes:

- Native and LLVM noop/helper fixtures, including eight incoming argument
  registers, bound-global shadowing, side-effect arguments, managed fallbacks
  and coroutine execution. Object checks verify entry returns before frame
  allocation and the unchanged debug/profile and managed-frame fallbacks.
- The complete embedded arena-stress suite: one/two/four workers, statistics,
  private stacks, undersized arenas, constrained arenas, debug and optimisation
  none/aggressive.
- Embedded stack migration under debug, none and aggressive optimisation,
  including deep and single-worker cases.

The existing arena/migration scripts normally use shared providers. For this
embedded check, the retained `entry-static` wrapper adds only
`--static-runtime --static-stdlib` to `build` invocations, forwarding all other
arguments to the authenticated compiler. Final matching shared-provider and
self-hosting verification remain required after compiler changes finish.

`CHECKOUT` denotes the repository root in [binaries.sha256](binaries.sha256).
[inputs.sha256](inputs.sha256) identifies compilers and changed sources;
[providers.sha256](providers.sha256) identifies the embedded providers.
Commands match the [zero-branch phase](../zero-branches/README.md), using
`entry-candidate`, `entry-cache` and `entry-WORKLOAD` for this candidate. Re-run
paired timing only after all compilation finishes:

```sh
ruby ../zero-branches/pair.rb "$CHECKOUT/.bench-work/coro-native-recovery" \
  logic entry FRESH_RESULTS
```

Build/verification logs, wrapper, executables and per-observation stdout/stderr
remain under `.bench-work/coro-native-recovery/entry-*`.
