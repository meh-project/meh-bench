# Refresh compiler CPU attribution after suffix allocation removal

The root compiler remains allocation-heavy after the measured suffix improvement.
The next bounded experiment is removing temporary qualified-name strings from
declared-type lookup. This report establishes attribution, not another throughput
or compiler-memory comparison. The wide/REV comparison remains experimental;
ordinary bytewise string comparisons stay in place.

The optimised, unstripped main compiler from `ce812354` was reused rather than
rebuilt: SHA-256 `f1ef514320944bdc3510f0c5db97cdb5769dec45d99bf520e741722f13758f8b`.
Its sources match the promoted suffix experiment; the recorded checkout revision
is `1475f838`. One full self-build uses generic ARM64/neon, balanced optimisation,
full static runtime/stdlib and one worker/shard, with fresh dependency caches.
No profile-symbols/debug flags disable direct optimisations. The produced compiler
passes the existing frontend reachability fixture; source, producer, driver and
revision guards pass. No concurrent benchmark ran.

Time Profiler 27.1 recorded a 72.742-second process lifetime. Analysis selects
only the launched root compiler PID, Running rows and the unique time-profile
table. External assembler, linker and LLVM-worker CPU are excluded. There are
57,985 CPU samples, representing 57.985 seconds of weight. Missing backtraces
retain 38 ms (0.066%) in the denominator and an explicit unavailable count.
Inclusive weights overlap and must not be added.

| Function/category | Inclusive CPU weight |
| --- | ---: |
| `arm64ExprType` | 16.32% |
| `arm64AllocateDecodedLocalHomes` | 13.94% |
| String concatenation | 11.47% |
| `arm64DeclaredType` | 10.03% |
| `strings.IndexOf` | 8.30% |
| `strings.copyStringBytes` | 6.27% |
| `strings.HasSuffix` | 4.09% |
| `strings.HasPrefix` | 2.89% |
| `arm64ClassFieldOffset` | 0.32% |

The predecessor profile attributed 25.98% to `HasSuffix`, before both return
cleanup and suffix changes. These are different builds/denominators, so their
percentage difference is not another measured speed-up. The seven controlled
suffix build pairs remain the throughput evidence: 28.65% faster and unchanged
802.5 MiB median job peak RSS. Removing redundant allocations does not imply a
lower peak live-memory requirement.

Largest sampled leaves include object release (9.36%), byte-list release (7.28%),
concatenation (6.82%), raw allocation (6.54%), byte search (6.16%), list retain
(5.74%), allocator locking (4.83%) and raw freeing (4.21%). These are CPU weights,
not allocation counts, retained heap bytes or evidence to remove ownership work.

## Identify callers before changing code

| Direct caller relationship | Root CPU weight |
| --- | ---: |
| `arm64ExprType` → `arm64DeclaredType` | 9.75% |
| `strings.Contains` → `strings.IndexOf` | 7.26% |
| `arm64DeclaredType` → concatenation | 4.36% |
| `strings.Replace` → byte copying | 3.45% |
| `cacheKey` → concatenation | 2.95% |
| `strings.Join` → byte copying | 2.80% |

Declared-type lookup creates `"." + name` and `"." + candidate` repeatedly inside
interface, struct and class searches. A helper can check the preceding dot and
compare the existing suffix bytes, preserving lookup order and matching semantics
without those temporary strings. Start with these three loops. Keep original
output equivalence and existing qualified-name, generic and interface fixtures;
measure against the immediate suffix predecessor before any promotion.

Field-offset caching is currently a weaker target than allocation removal.
Later candidates are repeated Contains/IndexOf conversion and cache-key/string
construction, with their callers profiled before algorithm changes. No ownership
summaries, virtual expression allocation or ABI changes are introduced.

For future amd64, qualified-name matching and temporary-allocation removal are
architecture-independent compiler work. The same profile/caller method applies,
but no amd64 measurement is established here. Register allocation, tied operands,
call clobbers and instruction legality remain architecture-specific categories.

## Validate the profiler and reader

A fresh C probe spends four seconds in one known hot chain, two in another, then
one second idle, with a separate unused function. The recording gives 5,990 CPU
samples: hot A 66.26%, hot B 33.16%, correct caller chains and no idle/unused
function weight. An independent affine-recurrence checksum validates executed
work from recorded iteration counts. One missing-stack sample remains unavailable.

One consolidated reader control covers references, recursive-frame deduplication,
root-process filtering, Running/Waiting filtering, weights and missing stacks.
Nine table-driven malformed input cases reject: absent root, wrong process name,
dangling/wrong-type reference, duplicate ID, invalid weight, unknown missing-stack
marker, ambiguous table and truncated document. No permanent test entrypoint was
added. The original ephemeral reader was missing; this streaming reader replaces
it rather than rebuilding a large XML DOM. Its source and caller extension are
retained beside this report for reuse.

The first reader rejected the real empty missing-stack sentinel; explicit support
and the control above corrected that rejection. The first resource wrapper could
not query clock rate inside the sandbox; its function tables completed, but that
wrapper returned failure. A successful host resource run with caller attribution
then reproduced the self/inclusive tables byte-for-byte: 34.20 seconds and
106,840,064 bytes peak reader RSS. These are analysis-tool costs, not compiler
memory results. Recording/export similarly needed host profiler access beyond
the sandbox; the successful recordings/export use that access.

Raw native recordings, XML exports, controls, source/tool/producer identities,
generated compiler and reproduction driver remain in the ignored work folder.
Selected tables are committed here; host metadata stays outside Git. Archive
verification and retention are recorded below when completed.

The archive has 408 payload files, independently extracted and hash-verified:
SHA-256 `6c6fd9ecb7014f32822fe9a7277e02aa6415ac45ab72a2ee68d5d1baff33c950`.
Only the completed dependency cache and verification extraction were removed;
recordings, XML and the reusable unstripped producer remain. Local evidence is
not an off-host backup. The complete work folder remains below 3 GB.

The later prefix experiment independently extracted `compiler.xml` from this
unchanged archive and checked it against both the archived manifest and original
before removing the 33,925,102-byte uncompressed export. The native recording,
analysis tables, reusable producer and complete archive remain. Restore that
archive member before rerunning this reader or the original input manifests;
the [retention record](../strings-prefix-no-copy-2026-10-21/old-profile-export-retention.tsv)
records its exact identity.
