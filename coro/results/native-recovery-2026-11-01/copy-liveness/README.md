# Remove dead caller-register copies across local control flow

The control is `96a51dd8` (`bool-leaf`); the candidate is `cfg-all`.
The existing local CFG and liveness solver now identify unused physical
register copies/constants across branches and loops in ordinary native runtime
functions. Only caller registers x0–x17 may lose an instruction. Results and
the hidden-result bank x0–x8 remain observable at returns; calls and unknown
effects observe all registers. Preserved/platform/frame/link registers retain
their assignments. No memory access, flag-setting instruction, frame layout,
growth reservation or unwind record is removed or moved.

Indirect branches, unresolved branches, deferred frames, duplicate labels and
analysis-budget failures keep their existing representation. Unsafe, naked,
debug, profiling, thread-sanitised and undefined-behaviour-sanitised functions
keep the existing cleanup policy. Proven compiled scalar leaves use the same
analysis. There is no public/runtime ABI change.

The initial restricted trial considers x9–x17 only; its complete samples and
inputs remain in [restricted](restricted/summary.tsv). The final trial includes
x0–x8 where every subsequent path overwrites the value before observing it.
Explicit return observations retain ABI results and hidden-result values.

Two sets of fifteen alternating pairs cover four unchanged workloads at one
and ten workers. Confirmation medians, milliseconds:

| Workload | Workers | Control | Candidate |
| --- | ---: | ---: | ---: |
| fanout | 1 | 30.330 | 29.587 |
| spawnlocal | 1 | 70.361 | 70.752 |
| pingpong | 1 | 279.334 | 275.571 |
| select | 1 | 80.694 | 80.333 |
| fanout | 10 | 103.161 | 104.986 |
| spawnlocal | 10 | 83.476 | 84.088 |
| pingpong | 10 | 351.808 | 344.930 |
| select | 10 | 100.275 | 99.610 |

Pingpong improves 1.3–1.5% at one worker and 1.6–2.0% at ten across both sets.
Other changes are small/mixed; no median latency regression exceeds 5%.
Descriptor preparation falls from 219 to 211 instructions. Dense local-task
RSS remains 222.6 MB on both sides.

The first two sets show higher maximum fanout RSS at ten workers. A further
31 alternating pairs do not reproduce that difference: maximum RSS is
19.612 MB versus 19.644 MB, and candidate median RSS is slightly lower.
All sets, including initial cold-execution outliers and this variability, are
retained in the raw samples and median/p95/peak-RSS summaries. This focused
comparison is not a complete eight-workload memory/latency acceptance result.

## Verification

- The complete typed machine corpus passes with native/LLVM producers,
  independent Apple/LLVM assemblers and C execution. New cases exercise branch
  joins, loops, partial MOVK updates, zero-extending word writes, overwritten
  argument/hidden-result values, retained return registers, unknown calls and
  preserved-register assignments. Source builders remain unchanged.
- Native/LLVM side-effect, atomic, Boolean-result and protected-mode checks
  pass. All 69 argument, FP, cancellation, reuse, small/private arena and trace
  runs pass with zero leaks.
- Complete arena stress and deep migration pass their existing policies.
- Three compiler generations reach the same normalised second/third hash,
  recorded in [selfhost-normalised.sha256](selfhost-normalised.sha256).
  Frozen source manifests match before and after rebuilding.

Compilation and other verification finish before timing. Both sides use
identical workload/runtime sources, balanced optimisation, static providers,
default arenas and dynamic workers. Source/compiler/binary/provider hashes,
build commands, validation-log hashes and raw samples are retained.
`SOURCE` denotes the checkout; `EVIDENCE` its ignored recovery directory.
Focused timing uses `bool-pair.rb`; the RSS check restricts it to fanout at
ten workers and increases the pair count to 31.

Work is paused at the user's request after this increment. Full latency
recovery, profiling of the remaining dominant costs, the final eight-workload
native/LLVM matrix and refreshed isolated shared-provider verification remain
unfinished. The isolated shared installation still contains the earlier
bounded-leaf checkpoint. The user's installation is unchanged.
