# Rejected scalar callback home packing

The `callback-only` trial carried the exact `rawCallFn` instruction item's
known scalar ABI into scratch-home eligibility. Other indirect calls remained
pinned. Callback-live values still used stack homes, with no new preserved
register values across suspension. The control is `c15da3ae` (`raw-values`).
The atomic operand trial was removed before building this isolated candidate.

This reduced `chanSendOwned` from 384 to 128 bytes, without changing its 282
instructions. A focused callback caller decreased from 144 to 48 bytes and
preserved high-bit words through recursive callbacks which spawn and wait on
another coroutine. Native/LLVM execution passed default, private and small
arenas at one/four workers, with zero leaks. The instruction corpus, independent
assembler/C controls, arena stress and debug/none/aggressive stack migration
passed. Exact-item provenance tests kept identical unmarked BLR instructions
pinned and kept callback-live words on the stack.

Nevertheless, two complete runs of fifteen alternating pairs show a latency
penalty. Confirmation medians are milliseconds:

| Workload | Workers | Control | Trial |
| --- | ---: | ---: | ---: |
| fanout | 1 | 31.127 | 30.767 |
| spawnlocal | 1 | 74.635 | 75.450 |
| pingpong | 1 | 319.590 | 330.374 |
| fanout | 10 | 103.552 | 103.267 |
| spawnlocal | 10 | 87.614 | 88.334 |
| pingpong | 10 | 422.307 | 436.783 |

The roughly 3.4% pingpong penalty repeats at both worker counts. Dense-task
RSS is essentially unchanged. The source change was therefore reverted;
smaller frames alone do not establish recovery. Its execution fixture remains
and independently passes with the unchanged compiler. The precise latency
mechanism remains unresolved.

All builds and other verification finished before timing. Both variants use
identical runtime/workload sources, balanced optimisation, embedded providers,
default arenas and dynamic workers. Initial observations, p95, maximum RSS
and closing hashes are retained. Build/timing commands follow the
[zero-branch phase](../zero-branches/README.md), substituting `callback-only`
and using `raw-values` as control. Compiler/source/provider hashes are included.
Ignored `callback-only-*` paths retain executables and logs, and
`callback-only-prototype.patch` retains the rejected source changes.

An earlier `scalar-callback` binary also included the subsequently rejected
atomic trial; its diagnostic samples remain ignored and are not this isolated
comparison. Fixture failures are retained: the initial placement alongside
another `runtime` module duplicated `main`, and a primary-module raw symbol
was not exported by LLVM. An isolated fixture and an imported callback with a
stable linker name correct both issues.
