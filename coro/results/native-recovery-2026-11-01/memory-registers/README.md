# Forward equivalent registers into memory operands

This focused comparison uses the `b152904d` compiler as `entry` and the
subsequent memory-operand forwarding change as `memory2`. Typed non-writeback
GPR loads and stores can use an equivalent register directly, including the
zero register for known-zero stores. Every memory access retains its width,
address, order and presence. Calls, control transfers and unsupported effects
forget identities. Partial GPR writes invalidate their full-word identity.
Source instruction objects remain immutable. Two forwarding/dead-copy rounds
allow dead value temporaries to expose redundant address copies.

Both variants use identical current runtime and benchmark sources, balanced
optimisation, embedded providers, default arenas and dynamic workers. All
compilation finished before timing. Each run uses fifteen alternating pairs
at one and ten workers, with unchanged workload sizes. Clean confirmation
medians are:

| Workload | Workers | Previous (ms) | Candidate (ms) |
| --- | ---: | ---: | ---: |
| fanout | 1 | 32.946 | 33.103 |
| spawnlocal | 1 | 77.698 | 76.679 |
| pingpong | 1 | 325.476 | 322.276 |
| fanout | 10 | 106.459 | 105.947 |
| spawnlocal | 10 | 89.786 | 89.023 |
| pingpong | 10 | 427.858 | 430.379 |

These changes are small (within roughly 1.5%) and do **not** demonstrate
complete recovery. Peak RSS is essentially unchanged. Complete initial and
clean confirmation samples, p95 and maximum peak RSS remain alongside this
record. Initial new-binary first-run outliers have not been removed. An
intermediate repeat overlapped a disassembly command and is retained only as
a diagnostic under `memory2-paired-confirm`; the clean repeat began after it
and all other verification finished.

Independent disassembly shows `coroDescriptorPrepare` decrease from 282 to
257 instructions, with the same 114 memory instructions and 80-byte frame.
`coroAcquire` decreases from 167 to 161 instructions with unchanged memory
accesses and frame. Other sampled channel/parking helpers also retain their
accesses and frames. This supports continuing to investigate register-placement
constraints rather than declaring the latency target recovered.

The final two-round producer passes the native machine corpus, Apple and LLVM
assembler controls and linked C execution controls. The added C controls cover
8/16/32/64-bit stores and loads, full and partial clobbers, memory-load clobbers,
known-zero stores and an untouched alternative destination. Unit controls check
calls, branches, system/atomic barriers and immutable source builders. An
initial test incorrectly required one combined forwarding/dead-copy round to
be a fixed point; removing dead temporaries can legitimately expose another
alias. Its output and the revised controls are retained in the ignored logs.

The rebuilt two-round compiler passes helper tests through stack, locals, neon
and LLVM, debug/profile/undefined/thread-sanitizer fallbacks, coroutine execution
and the extended noop/entry-return suite. The single-round prototype additionally
passed complete embedded arena stress and stack migration; final full-suite,
shared-provider and self-hosting verification remain required after compiler
changes finish.

`CHECKOUT` denotes the repository root in [binaries.sha256](binaries.sha256).
[inputs.sha256](inputs.sha256) identifies compilers and changed sources;
[providers.sha256](providers.sha256) identifies embedded providers. Build commands
match the [zero-branch phase](../zero-branches/README.md), using
`memory2-candidate`, `memory2-cache` and `memory2-WORKLOAD`. Re-run timing after
all compilation and verification finish:

```sh
ruby ../zero-branches/pair.rb "$CHECKOUT/.bench-work/coro-native-recovery" \
  entry memory2 FRESH_RESULTS
```

Build, validation and failure logs, prototypes, binaries and per-observation
stdout/stderr remain under `.bench-work/coro-native-recovery/memory*`.
