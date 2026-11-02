# Forward incoming arguments after register-copy optimisation

The control is `c15da3ae` (`raw-values`). The `setup2` compiler adds a final
whole-function stack-forwarding pass after register-copy optimisation. The
existing body pass remains. Parameter setup initially routes incoming words
through x0; copy optimisation exposes direct stores from their original ABI
registers, which can then supply body reads until an actual clobber.

All stores, frame layouts and growth checks remain. Calls, labels, SP changes
and unsupported effects invalidate forwarding facts. This adds no register
allocation across calls or suspension.

Two complete runs of fifteen alternating pairs give these confirmation
medians (milliseconds):

| Workload | Workers | Control | Candidate |
| --- | ---: | ---: | ---: |
| fanout | 1 | 31.094 | 30.646 |
| spawnlocal | 1 | 74.616 | 74.630 |
| pingpong | 1 | 319.293 | 310.624 |
| fanout | 10 | 103.940 | 103.315 |
| spawnlocal | 10 | 87.907 | 87.887 |
| pingpong | 10 | 421.144 | 417.910 |

The roughly 2.7% single-worker pingpong gain repeats; other changes are small.
RSS is essentially unchanged. Initial new-binary outliers remain in the initial
samples and p95. These results do **not** establish complete latency recovery.

Native/LLVM execution checks cover eight incoming words and high-bit values,
atomic calling operands and concurrent updates at one/four workers. A stack
pipeline object check verifies all eight parameter reads avoid stack reloads.
Existing managed, debug and profiling fallbacks pass. The current machine
corpus, independent Apple/LLVM assembler and C execution controls also pass.
Sampled runtime frames retain their sizes; `coroDescriptorPrepare` replaces
three memory operations with register moves.

The initial attempt placed forwarding before copy optimisation, and the new
object assertion correctly failed. A fresh-cache build and a temporary trace
confirmed that the incoming registers were hidden by x0 setup copies. Moving
the added pass after copy optimisation fixes the assertion. The trace is
removed from production; failed logs and diagnostic compilers remain ignored.
Full runtime/provider and self-host gates remain required after final compiler
changes.

All compilation and other verification finished before timing. Both variants
use identical runtime/workload sources, balanced optimisation, embedded
providers, default arenas and dynamic workers. Source/compiler/provider hashes,
raw samples, median/p95/maximum RSS summaries and closing binary checks are
retained here. Build/timing commands follow the
[zero-branch phase](../zero-branches/README.md), substituting `setup2` with
`raw-values` as control. Ignored `setup2-*` paths retain executables and logs;
`setup-forward-*` and `setup-trace-*` retain the initial diagnostics.
