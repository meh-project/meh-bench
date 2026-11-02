# Reject an additional copy pass after helper expansion

The control is `4b41b8c7` (`simple-condition`). The `inline-copies` trial omits
unused clone return labels and runs the existing physical copy optimiser after
final helper expansion, with frame-specific recognition kept conservative.
Ordinary frame layouts, memory accesses, calls and growth checks remain.

The complete native/LLVM machine corpus, independent assemblers and C checks,
native/LLVM side-effect/protected-mode tests and all 69 coroutine argument,
FP, cancellation, reuse, migration and trace executions pass with zero leaks.
Descriptor preparation falls from 219 to 217 instructions.

Two sets of fifteen alternating timing pairs show no useful latency gain.
Single-worker fanout regresses about 1.2–1.3%, and ten-worker pingpong about
1.4% in both sets. Local spawning changes are small and inconsistent across
worker counts. RSS is essentially unchanged. The extra pass and clone-label
changes are fully reverted; production remains at `4b41b8c7`.

[Initial samples](initial-samples.tsv), [confirmation samples](samples.tsv),
median/p95/peak-RSS summaries, input/compiler/binary/provider hashes and build
commands are retained. Both sides use identical sources, balanced optimisation,
static providers, default arenas and dynamic workers. Compilation and all
verification finish before timing; initial cold-execution outliers remain.
`SOURCE` denotes the checkout and `EVIDENCE` its ignored recovery directory.

The ignored `inline-copies-*` files retain the prototype patch, test/build logs,
binaries and disassemblies. This trial does not establish coroutine recovery.
