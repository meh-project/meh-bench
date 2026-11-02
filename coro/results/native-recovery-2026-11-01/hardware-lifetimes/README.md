# Preserve scalar homes through explicit hardware effects

This focused comparison uses `a3a23cbe` as `memory2` and the subsequent
call-free barrier refinement as `hardware`. Flag-only comparisons, selected
exclusive accesses/release stores, CLREX and the CPU YIELD hint cannot relocate
a Meh stack. Their physical register operands are already reserved by the
whole-function scan. Eligible scalar homes may therefore remain in unused
caller registers across them. Calls, suspension and unsupported effects retain
their barriers. No new preserved-register values cross calls.

Both variants use identical current runtime and benchmark sources, balanced
optimisation, embedded providers, default arenas and dynamic workers. All
compilation/verification finished before timing. Fifteen alternating pairs
use unchanged workloads at one and ten workers. Confirmation medians are:

| Workload | Workers | Previous (ms) | Candidate (ms) |
| --- | ---: | ---: | ---: |
| fanout | 1 | 33.083 | 31.402 |
| spawnlocal | 1 | 77.888 | 76.929 |
| pingpong | 1 | 323.321 | 315.879 |
| fanout | 10 | 106.141 | 105.496 |
| spawnlocal | 10 | 91.287 | 90.093 |
| pingpong | 10 | 430.489 | 423.482 |

Both runs improve single-worker fanout by about 5%; other changes are smaller.
RSS remains essentially unchanged. Initial and confirmation samples, p95 and
maximum peak RSS are retained. Initial new-binary first-run outliers remain;
confirmation contains a higher ten-worker fanout tail observation, despite a
slightly improved median. These observations do **not** establish complete
recovery or final acceptance.

Disassembly confirms unchanged sampled frame sizes. `coroDescriptorPrepare`
decreases from 257 to 236 instructions and 114 to 99 memory instructions;
`coroAcquire` replaces 20 stack accesses with register moves. The unsupported
callback-containing `chanSendOwned` retains its frame and instruction layout.

The native machine corpus and independent Apple/LLVM assembler controls pass.
Focused controls cover flag-only arithmetic/logical comparisons, exclusive
loads/stores, status-register W/X aliases, CLREX/YIELD and retained instruction
order. Existing negative tests keep homes on the stack across calls, branches
containing calls and unsupported system instructions. The initial fixture used
a constructor that `LogicalImmediate` does not provide; explicit field setup
corrects it, and the failed command output is retained.

The extended native/LLVM execution fixture preserves high-bit scalar words
through CAS, comparisons and an ordinary out-of-line call. Object checks verify
actual caller-register allocation, status alias exclusion and the absence of
preserved-register saves. Managed, debug and profiling fallbacks pass. All 69
coroutine argument/FP/cancellation/reuse/stack/trace runs pass with zero leaks,
including private and small arenas and 1/2/4/10 worker configurations. Final
shared-provider, complete-suite and self-hosting checks remain required after
compiler changes finish.

`CHECKOUT` denotes the repository root in [binaries.sha256](binaries.sha256).
[inputs.sha256](inputs.sha256) identifies compilers and changed sources;
[providers.sha256](providers.sha256) identifies embedded providers. Commands
match the [zero-branch phase](../zero-branches/README.md), using
`hardware-candidate`, `hardware-cache` and `hardware-WORKLOAD`. Re-run timing
only after all compilation and verification finish:

```sh
ruby ../zero-branches/pair.rb "$CHECKOUT/.bench-work/coro-native-recovery" \
  memory2 hardware FRESH_RESULTS
```

Build, validation/failure logs, executables, disassemblies and per-observation
stdout/stderr remain under `.bench-work/coro-native-recovery/hardware-*`.
