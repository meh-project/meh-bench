# CPU costs after canonical register handling

Fresh calibrated profile of accepted main `828f8fbd`, using a new unstripped
compiler built with the normal static self-host policy: `-O2` (balanced), runtime
`auto`, generic ARM64/neon, one worker/shard. Producer SHA-256
`eb7308bae7c379ab9efe46c8668e34d83a5d70b17d3d1cefd41034797c079f08`,
9,633,952 bytes. Root and installed compilers remain untouched.

Earlier symbol-preserving diagnostic producers used runtime `full`, whereas
normal self-host producers use `auto`. Their profiles remain diagnostic evidence
for that variant; percentage differences across these policies are not speedup
measurements. The accepted seven/fifteen-pair throughput comparisons used matched
normal producers and remain valid. This profile's **workload** still builds the
full-runtime compiler used by that fixed-input timing cohort. Producer policy and
workload policy are separate.

Time Profiler 27.1 (27A9275), Apple M1 Max/Mac Studio, 32 GB RAM. Root PID 88626,
lifetime 39.518509 seconds. Denominator: **29,963 Running samples / 29.963 seconds
CPU weight**, including 29 ms of unavailable backtraces (0.097%). External
assembler/linker CPU is excluded. All runs are serial. Inclusive costs overlap.

| Inclusive compiler CPU cost | Percentage |
| --- | ---: |
| Expression-type resolution | 17.71% |
| Decoded local allocation | 8.22% |
| Stack-value forwarding | 8.12% |
| Declared-type resolution | 6.65% |
| Local used-register collection | 1.61% |
| Register-identity conversion | 0.95% |
| Built-in type-name resolution | 0.63% |

See [inclusive](top-inclusive.tsv), [self](top-self.tsv), [caller](callers.tsv)
and [coverage](coverage.tsv) tables. Self costs include byte copying 6.73%, release
6.19%, string release 5.85%, concatenation 5.60%, map iteration 5.39% and allocation
5.20%. These are leads, not proof that ownership or allocation is redundant.

## Call-site attribution and next experiment

Declared-type resolution under expression typing accounts for 1.923 seconds /
6.42% of root CPU. The two `new` predicate queries alone account for 1.736 seconds /
5.79%: synchronisation-kind testing 2.86%, then struct-kind testing 2.94%.
Additional constructor return queries are present but sparsely sampled.
[All eleven static call sites](constructor-sites.tsv) retain individual weights,
including zero sampled weight. No predicted throughput gain follows directly.

The bounded next experiment resolves a constructor's declared type once per
query and reuses the local result for predicates and returns. Preserve buffer,
list/map shortcuts, class suffix scans, qualifiers and resolution order. Do not
cache mutable type descriptors across queries. A struct constructor can currently
resolve the same type three times; local reuse avoids repeated scans and temporary
descriptor allocation without changing precedence.

Keep this isolated until actual old/new descriptor and freshness checks,
constructor/synchronisation/container semantics, unchanged programme output,
three-generation static self-host and paired compiler/resource measurements pass.
Reuse existing test families; no new permanent test entrypoint is needed.
Preserve cache v21 only while generated output remains equivalent. Future amd64
can use the same local query-reuse principle, subject to its own correctness and
cost gates; no amd64 gain is claimed.

Dense register IDs/forwarding epochs are lower priority now: register conversion
under forwarding is 0.10%, and its individual map get/set/new/free edges are each
below 0.15%. Do not justify a structural rewrite with the stale pre-change 3.47%
register-conversion profile.

## Profiler controls and retention

Original reader/probe/controls are authenticated against the preceding CPU
archive. Only eight map names are added to detailed caller selection; weight
parsing is unchanged. Fresh checksum, hot/caller ratios, idle/cold exclusions and
ten reader controls pass. The primary reader uses 21.29 seconds / 91,963,392-byte
RSS, distinct from compiler memory.

An additional reader attributes selected parent frames to linked instruction
addresses. The existing native probe independently verifies ASLR normalisation
and the arm64 non-leaf return-PC-minus-one convention against disassembled `bl`
instructions. Every sampled compiler address matches a direct declared-type call;
site weights sum exactly to the original caller edge. Coverage, inclusive and self
tables remain byte-identical. This reuses recordings and adds no compiler run.
The additional reader uses 20.20 seconds / 85,934,080-byte RSS.

Warm/profile workload images are raw byte-identical, SHA-256
`3fa3b83ef7dabe1cfff4e57fc539274f9de7ae826f14c21f4ffff76eaf5e9beb`.
Frontend, source/tool/producer, revision and worktree closing guards pass.
Telemetry environment variables are unset. Heap bytes/allocation counts remain
unavailable; no RAM reduction is inferred from this CPU profile.

The normal-policy producer archive is independently extracted with per-file
size/SHA, full stream consumption and closing-original checks before its completed
cache is retired. SHA-256:
`9c7e93bf460749d77f7331ad893371d5a77821f4f974ac0b58f722e85b93e48a`.
The unique producer and previous normal/full diagnostic images remain available.

Four completed owned experimental checkouts are independently archived and
verified before ordinary Git worktree removal. Branches, commits, sparse patterns,
restore metadata and canonical compilers remain; see
[completed compiler checkouts](completed-checkouts.tsv) and
[completed string prototypes](completed-prototype-checkouts.tsv).
Future profiling requires 350 MB staging reserve beneath the strict 3 GB work
folder limit. Archives are local retention, not an off-host backup.

CPU evidence archive: 457 payload files plus two manifests, SHA-256
`609996e81581de900f7b044ba3998ba15aa5a6888d947b156c15a3bce146e0ab`.
Independent extraction checks every size/hash, full consumption and closing
originals before retiring only the completed dependency cache and identical warm
output. Native recordings, XML, analyses and controls remain. Restore archived
paths before replaying historical guards. Work-folder usage after retention is
2,695,761,920 bytes.

Later retention independently re-extracts the two derived XML exports from this
authenticated archive and verifies sizes/SHA, full consumption and closing
originals before retiring their working copies. Native recordings, analyses and
archive remain. Restore `compiler.xml` and `probe.xml` before replaying readers;
the [next experiment](../arm64-constructor-type-reuse-2026-10-22/README.md)
records this retention and its initial correctness gates.
