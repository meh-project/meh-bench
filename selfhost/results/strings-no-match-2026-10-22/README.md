# Long-pattern search guard: deferred experiment

Candidate `1745ac51` on `experiment/strings-no-match` adds two lines inside the
existing long-pattern branch: reject `from > len(hay) - len(needle)` before
allocating the 256-entry skip table. The short-pattern source path stays unchanged.
**Deferred at phase closure.** Main retains the independently verified test update
(`77c3a8fc`), while the two-line optimisation remains on its experiment branch.
Seven compiler pairs show no overall compiler speed or memory gain. The targeted
benefit does not justify extending this optimisation phase; remaining programme
and policy acceptance gates were not run.

The preceding cold profile identified string search as an allocation lead, not a
promised speedup. The guard preserves empty-pattern return-before-clamping,
negative offsets, default-empty strings and nil byte lists. Subtracting the two
nonnegative lengths avoids an overflowing `from + needle_length` check. No public
behaviour, runtime ABI, floating-point code or compiler representation changes.
Library source fingerprints provide invalidation; backend revisions are unchanged.

## Verification

All builds use authenticated producer
`d7eada70fb54a80d75abdc128dbedbcc8acef238fc959ee61ed9e7e956f1c45c`,
explicit full/static libraries, balanced optimisation and one worker/LLVM shard.

| Library / backend | Existing strings family | Temporary helper oracle |
| --- | ---: | --- |
| Unchanged / direct | 143 checks pass | — |
| Unchanged / LLVM | 143 checks pass | — |
| Candidate / direct | 143 checks pass | 11,552 cases per representation; nine assertions pass |
| Candidate / LLVM | 143 checks pass | Same cases/assertions pass |

The shared oracle extracts actual old/new generic helpers and compares both
string and byte-list instantiations with an independent simple scan. It batches
19×19 length pairs, four match/mismatch placements and eight offsets including
signed minimum/maximum. Separate default-empty/nil rows preserve original offsets.
No standalone permanent test runner is added. The public fixture adds a four-row
longer-pattern table and exact-final-boundary Count case, replacing an exact
repeated empty-pattern assertion: 135 → 143 checks in the existing family.

## Measured results

Seven complete compiler pairs show unresolved wall change **+0.413%** (bootstrap
95% interval −0.2237% to +0.7020%); role medians are 31.34 / 31.53 seconds.
User CPU rises **0.1771%** (+0.0709% to +0.2483%). Peak RSS is effectively unchanged:
role medians 851,673,088 / 851,689,472 bytes. This is a small compiler CPU cost,
not a compiler-throughput or RAM gain. All sixteen cold/warm outputs match under
the existing normaliser, with unchanged 8,973,984-byte target images and matching
runtime objects. The separate cold observation is 42.22 / 42.04 seconds.
Original three-pair rows remain intact in the seven-pair extension.

The symbol-bearing candidate producer is
`574a8eb6ffb4164bc23b4ab39ce52f8a66f2932332469cb1701fd32461f00147`,
9,732,208 bytes, matching its predecessor's file size. Independent linked-code
inspection proves each producer's helper matches its tested probe instruction
for instruction after normalising linked branch/call addresses. The new string
helper adds 16 instructions (64 text bytes), retaining its 304-byte entry frame.
[helper-identity.tsv](helper-identity.tsv) records both instruction hashes.

A single native image contains actual old/new generic helpers; runtime arguments
select the implementation and supply inputs. Every execution checks its checksum.
Elapsed nanoseconds include spawn/wait and the timeout/time wrappers; BSD CPU/RSS
observations remain separate. Allocation telemetry is outside timed runs.

| Search input | Pairs | Median paired elapsed change | Bootstrap 95% interval |
| --- | ---: | ---: | ---: |
| Empty haystack, long pattern | 7 | −94.5305% | −95.1616% to −94.3109% |
| Pattern longer than haystack | 7 | −94.5693% | −94.7888% to −94.2053% |
| Offset beyond last valid start | 7 | −94.5724% | −94.8035% to −94.4482% |
| Exact full match | 15 | +0.4191% | −0.2054% to +0.9237% |
| Match at head | 15 | +0.0424% | −1.0793% to +1.0475% |
| Match at tail | 15 | −0.2001% | −1.2821% to +0.9162% |
| Valid range, absent pattern | 15 | +0.0998% | −0.2412% to +0.5529% |
| Short-pattern control, 100× more work | 15 | +0.2954% | −1.8832% to +0.8722% |

Impossible searches save exactly 400,000 raw allocation calls across 50,000
searches: eight calls per search, including skip-table growth. Valid controls'
allocation counts match. These are allocation-call observations, not live heap
bytes. Timed programme peak RSS is unchanged at 1,490,944 bytes. Both helper entry
frames are 304 bytes; they are not whole-programme peak stack measurements.

Valid controls show no resolved change; their intervals and every original row
remain in `micro/`. The original 50,000-call short control is dominated by startup
variation; the separate five-million-call control improves precision. Original
seven-pair rows remain byte-for-byte intact when extending the four valid long
controls to fifteen. No general programme speed or RAM improvement is claimed.
The initial argument-indexing preflight recorded no timed cohort and is retained
in raw evidence. No compiler fix is claimed for that fixture error.

Three-generation static self-host verification reached an identical second/third
fixpoint, and the resulting compiler passed the reachability fixture check.
[selfhost/](selfhost) retains the procedure, diagnostic log and identities.
The remaining policy, cancellation and programme controls are prerequisites if
this experiment is revisited; this report does not establish release acceptance
for the candidate. No new permanent benchmark/test runner is introduced.

## Reproduction

[verification.tsv](verification.tsv) records results and output identities.
Input/source/producer hashes and verbatim `definitions/` preserve the commands,
fixtures and patch; `source-definitions.tsv` maps them to the archive. SHA256SUMS
and the shared [archive inventory](../raw-archives.tsv) identify raw evidence
outside Git. The 62-file correctness, 964-file measurement and 1,037-file seven-pair archives
were independently extracted and authenticated before retiring completed caches
and duplicate images. Original producers, probe image and observations remain. Restore recorded paths before
replaying historical manifests.

Follow the [shared procedures](../../../../meh-docs/test-inventory.md). For future
amd64, reject impossible work before allocating, preserve boundary contracts and
measure the unaffected/common paths as well as the improved case. This shared
library idea has no measured amd64 result.
