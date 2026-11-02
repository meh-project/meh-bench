# Admit Boolean results to the compiled leaf proof

The control is `4b41b8c7` (`simple-condition`). The `bool-leaf` compiler permits
a single Boolean result in the existing bounded compiled-body inliner.
Booleans already return a normalised word in x0; the copied body retains that
lowering. Parameter eligibility, ordinary frames, pinned Boolean homes,
call-free/caller-register proof, size budgets and protected-mode policy remain.
There is no runtime ABI change.

This reaches looping channel-readiness helpers that the earlier AST inliner
cannot expand. `chanHasReceiver` is linked in the control and disappears after
expansion/dead stripping in the candidate. Inspection also established that
the counter-mode helper was already handled by the AST inliner; its source
call count does not represent additional eliminated machine calls.

Two full sets of fifteen alternating pairs include select as well as the
three previous focused workloads. Confirmation medians, milliseconds:

| Workload | Workers | Control | Candidate |
| --- | ---: | ---: | ---: |
| fanout | 1 | 28.598 | 27.858 |
| spawnlocal | 1 | 69.843 | 68.698 |
| pingpong | 1 | 279.654 | 276.849 |
| select | 1 | 79.014 | 78.693 |
| fanout | 10 | 105.456 | 105.826 |
| spawnlocal | 10 | 82.336 | 82.375 |
| pingpong | 10 | 350.270 | 348.407 |
| select | 10 | 99.659 | 98.942 |

Single-worker fanout improves 2.4–2.6%, local spawning 1.6%, and pingpong
1.0–1.6% across the two sets. Other changes are small. No median regression
exceeds 5%; dense-stack RSS is essentially unchanged. Initial cold-execution
outliers remain in the initial samples and p95.

The complete native/LLVM machine corpus, independent assembler/C controls and
all 69 coroutine argument, FP, cancellation, reuse, migration and trace cases
pass with zero leaks. A source fixture exercises Boolean returns through a
loop, early returns and high-bit values with native/LLVM execution at one/four
workers. Its object retains the helper call with the previous compiler and
removes it with the candidate; debug/profile objects retain the call. The loop
ensures this exercises compiled-body expansion rather than the AST inliner.
Existing managed, atomic, scalar-comparison and parameter-forwarding controls
also pass.

Compilation and other verification finish before timing. Both sides use
identical workload/runtime sources, balanced optimisation, static providers,
default arenas and dynamic workers. Each timing set contains 240 executions.
Input/compiler/binary/provider hashes, validation-log hashes, build commands,
raw samples and median/p95/peak-RSS summaries are retained. Timing uses the
preceding focused controller with select added to its workload array.
`SOURCE` denotes the checkout; `EVIDENCE` its ignored recovery directory.
The select control is built afresh with the preceding compiler and identical
flags; the other control executables are retained from that phase.

Full latency recovery and final compiler self-hosting, provider and complete
eight-workload gates remain required after the remaining compiler work.
The isolated installation still contains the bounded-leaf checkpoint; the
user's installation is unchanged. The broad byte-loop audit remains last.
