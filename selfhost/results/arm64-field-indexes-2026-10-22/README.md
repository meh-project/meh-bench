# Stable field-position lookup: deferred

The isolated candidate `b20892eb` on `experiment/arm64-field-indexes` caches only
field indices (including -1), keyed by descriptor identity and exact field name.
A total 1,024-query limit retains the original linear fallback. Field types and
layout stay live; descriptor names/order are fixed before enabling the cache.
No compiler change from this experiment is promoted to main.

Three alternating warm pairs show a median paired wall saving of **0.781%**
and user-CPU saving of **0.946%**, with median peak RSS **311,296 bytes higher**.
This falls below the preferred improvement range and adds a small memory cost.
Do not infer a seven-pair result, broad acceptance, or static self-host verification.

| Pair | Baseline wall (s) | Candidate wall (s) | Saving |
| --- | ---: | ---: | ---: |
| 1 | 32.08 | 31.77 | 0.966% |
| 2 | 32.02 | 31.77 | 0.781% |
| 3 | 32.04 | 32.00 | 0.125% |

| Warm median | Baseline | Candidate |
| --- | ---: | ---: |
| Wall (s) | 32.04 | 31.77 |
| User CPU (s) | 28.57 | 28.27 |
| System CPU (s) | 3.48 | 3.48 |
| Peak RSS (bytes) | 851,623,936 | 851,935,232 |
| Generated executable (bytes) | 8,957,472 | 8,957,472 |

Paired percentages differ from ratios of role medians. Separate cold observations
were 43.45/42.92 seconds and 900,431,872/900,595,712 bytes RSS; these are excluded
from warm statistics. Heap allocation and programme runtime were not measured.

The accepted baseline symbol producer starts `8178c9c4`; candidate SHA-256 is
`482c4f83358182cce32f1554138a1bd61dc854a0f1ca7e071188aec9482fcbdb`
(9,732,352 bytes). Both use matching static, unstripped, O2 generic/neon builds.
The existing comparison harness builds fixed main compiler/library sources with
one worker and one LLVM shard, separate role caches activated at one pathname,
and balanced optimisation. All generated compiler images are byte-identical.
Fifteen assembly comparisons also pass unchanged, including allocation, frame,
callable fields, interfaces, debug, size, sanitiser and Cortex-A76 cases.
No backend cache revision changes.

The existing constructor/class-lookup family passes with both producers under
direct and LLVM, including zero-leak checks. Its shared actual-helper image adds
a table for exact/duplicate/empty/missing names, descriptor identity, negative
hits, mutable type visibility, capacity/fallback and disabled/reenabled mutation.
These tests remain with the unpromoted experiment; no new permanent runner.

Initial failures are retained. Comparing maps with nil was corrected to use the
map lookup's found flag. An unrelated LLVM fixture defect emits `store i64 null`
for a class-list literal containing nil; the reproduction and IR are archived.
Nil descriptor queries remain tested directly, outside that list literal. No
LLVM compiler fix or claim of fixing that defect is made here. Controller
preflight failures and their corrected runs are preserved separately.

`screen-evidence.tar.gz` contains raw observations, source/compiler/tool hashes,
flags, controllers, guards, logs, fixtures and nested reproduction/unit archives.
The complete 326-file payload was independently extracted sequentially, checked
for size/SHA, PAX paths, hardlink identities, inventory, gzip trailer and closing
original identities before completed caches and duplicate outputs were retired.
Restore receipt-listed paths before replaying old manifests. Candidate sources
and producers remain available separately; the unrelated mld binary is untouched.

Next investigate fresh string-concatenation temporaries: the accepted CPU profile
attributes 7.47% inclusive/5.24% self to strConcat. Consuming a proven fresh left
concatenation result may avoid intermediate allocation without alias analysis.
Keep operand order, manual ownership and runtime fallback behaviour. Geometric
capacity can increase memory, so measure rather than assume a benefit. This is
also an applicable future amd64 lowering idea; LLVM already appends chain results.
