# Keep the scanner snapshot experiment isolated

The fresh CPU profile assigned 3.53% inclusive / 2.77% self weight to scanner
byte matching. Checkpoint `81bf7d1f` on `experiment/arm64-scanner-snapshot` retains
the source list and starting position in locals during comparison. Failure
leaves the cursor unchanged; successful matches still call `advance()`. The
owning source local enables the existing safe primitive-list read optimisation.
Disassembly confirms one source retain for the operation replaces a retain/
release pair on every comparison iteration. The pattern parameter still uses
its conservative borrowed-parameter path. Matcher entry frame grows 320 → 336
bytes; the symbol-bearing producer remains 9,732,208 bytes.

The existing text-module family gains sixteen previously missing assertions,
using shared table setup for empty input, nonzero starting offsets, newline
matches, exact end, overflow and first/late mismatch cursor state. All 76 checks
pass for both original and candidate libraries under direct and LLVM lowering.
Only this independently useful coverage is promoted to main; no runner is added.
The production scanner remains unchanged on main.

Three alternating warm full-compiler pairs use the accepted immediate
predecessor and candidate with matching static normal-runtime symbol producers,
generic/neon balanced workload, one worker/shard, role-specific warmed dependency
caches activated at one pathname. Cold observations remain separate.

| Pair | Baseline wall s | Candidate wall s | Saving |
| --- | ---: | ---: | ---: |
| 1 | 32.24 | 32.04 | 0.62% |
| 2 | 32.29 | 31.99 | 0.93% |
| 3 | 32.23 | 31.99 | 0.74% |

Median paired saving is 0.745%; median user CPU is 28.66 → 28.46 seconds. Median
peak RSS is 851,738,624 → 851,722,240 bytes, effectively unchanged. Both generated
compiler outputs are 8,973,984 bytes and pass complete UUID/signature-normalised
identity, frontend validation and runtime-object repeatability/equality. The
fixed compilation workload uses main's unchanged library source: the producer's
internal scanner differs, while the programmes it compiles remain identical.
No new programme runtime claim is made.

This screen is below the preferred improvement range and adds a small stack
cost. Leave it experimental and stop here, without claiming a confirmed general
speedup or spending full self-host/lifecycle/runtime acceptance on a marginal
candidate. No backend cache revision or installed binary changes. The additional
pattern-local snapshot and wider matches are untested ideas, not accepted work.

The first harness attempt stopped at sandbox-denied CPU metadata, before any
sample. Its files are preserved. The host-permitted run completed all eight
builds, source/tool/producer guards and image comparisons. Its outer wrapper
then checked the experiment's relative manifest from main, producing exactly
the two expected changed-file mismatches. Rechecking the unchanged manifest
from the recorded experiment worktree passes every entry. Preserve both logs;
no observation was discarded or rerun. `closing-guard-note.txt` records this.

The full 207-file archive passed independent sequential extraction to a bounded
single-file temporary copy, per-file size/SHA, hardlink identities, complete
inventory, gzip trailer and closing-original checks. This avoids simultaneously
restoring all caches near the 3 GB work-folder ceiling. Only completed caches
and duplicate benchmark outputs were then retired; the source patch, producers,
measurements and full archive remain. The final archive-driver log is recorded
separately after archive closure. Current-profile trace/XML working copies were
first independently streamed and compared with authenticated archive
`fcbb992814804963a61e13a52dc69343bc7ac1756e30b432a7087f809611f6ab`;
`retired-profile-raw.tsv` records their archive-only paths. Restore retired paths
before replaying historical guards. Work-folder use after cleanup is about 2.83 GB.

Future amd64 can test local source snapshots with its own lowering. More useful
allocation leads now include temporary string concatenation and private string
accumulators with multiple return values; see `next-step.md`. Existing ARM64
private accumulators already call `strAppend`, so do not duplicate that mechanism.
