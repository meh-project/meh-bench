# Branch directly on simple integer comparisons

The control is `030a2be3` (`inline-leaf`). The candidate (`simple-condition`)
reuses the existing proof that an integer expression leaves x9 intact, allowing
direct comparison branches for literal constants, groups, negation/complement
and unshadowed full-word integer conversions. Evaluation order, conversion and
signed/unsigned comparison selection remain unchanged. Calls, mutable globals,
computed constant initialisers and unsupported forms retain the ordinary
whole-expression path. Protected-mode policy is unchanged.

Two complete sets of fifteen alternating pairs give these confirmation
medians, milliseconds:

| Workload | Workers | Control | Candidate |
| --- | ---: | ---: | ---: |
| fanout | 1 | 28.883 | 28.543 |
| spawnlocal | 1 | 70.001 | 69.985 |
| pingpong | 1 | 289.119 | 279.584 |
| fanout | 10 | 104.699 | 105.557 |
| spawnlocal | 10 | 82.660 | 81.539 |
| pingpong | 10 | 353.063 | 350.921 |

Single-worker pingpong improves 2.6–3.3% across the two comparisons. Other
changes are small; no median regresses by more than 5%. Initial cold-execution
outliers remain in the initial samples and p95. Coroutine descriptor preparation
falls from 222 to 219 instructions and no longer materialises two Booleans.
Its ordinary frame/growth representation remains unchanged. Dense-stack RSS
is essentially unchanged.

The complete typed machine corpus passes with native and LLVM producers,
independent Apple/LLVM assembly and C execution controls. New cases execute
all six comparisons against negative literals, a bound literal constant and
an unsigned complemented value over boundary/high-bit inputs. A shadowed cast
keeps whole-expression evaluation. Native/LLVM programme execution also tests
negative/complemented/grouped/cast operands, named constants and signed extrema
at one/four workers with zero leaks. An object check rejects Boolean
materialisation in that fixture. Existing raw-store safety, atomics,
eight-parameter forwarding and managed/debug/profile fallback controls pass.

All compilation finished before timing. Both variants use identical runtime
and workload sources, balanced optimisation, static providers, default arenas
and dynamic workers. [Inputs](inputs.sha256), [build commands](commands.sh),
[binaries](binaries.sha256), [providers](providers.sha256),
[validation-log hashes](validation-logs.sha256), [raw samples](samples.tsv)
and median/p95/peak-RSS summaries are retained. Focused timing uses the preceding
[bounded-leaf comparison](../bounded-leaf-inlining/README.md) controller,
substituting these compiler labels. `SOURCE` denotes the source checkout and
`EVIDENCE` its ignored `.bench-work/coro-native-recovery` directory.

This is an independently tested increment. Complete coroutine recovery,
final compiler self-hosting/provider gates and the final eight-workload matrix
remain required after the remaining compiler work. The verified isolated
installation still contains the preceding bounded-leaf checkpoint. The user's
installation is unchanged, and the byte-loop audit remains last in the queue.
