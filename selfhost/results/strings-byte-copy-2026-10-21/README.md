# Stop raw byte-copy candidate at the script compatibility gate

The isolated candidate `3570d06b` validates complete positive copy ranges once,
then uses existing byte-sized raw loads/stores in a forward loop. The original
indexed body remains the fallback for invalid ranges and non-positive counts.
This follows the [fresh profile](../arm64-cpu-after-prefix-2026-10-21/README.md),
which attributes 9.13% inclusive compiler CPU to the existing copying helper.

**Do not promote this candidate.** The first self-host build stops before native
compilation: script validation rejects raw operations in imported strings code.
The compiler's ordinary mehkfile build imports that module. Existing script
host shortcuts for public Join/Replace/Repeat do not exempt the complete module
from validation. No performance gain is established, and no generation or
ordinary build pair completed. Production library/compiler sources stay intact.
Broadening script exemptions or introducing a native runtime entry point would
expand this bounded experiment and its compatibility/ABI obligations; neither
is attempted here. No repeated compiler fixes or bypassed gate follows.

## Correctness evidence and independently retained tests

The existing strings family plus a temporary actual-old/new helper oracle passes
both direct ARM64 and LLVM: 135 family checks and 17 oracle summary assertions
per backend. The oracle batches **12,288 comparisons** across separate buffers,
same-list aliases and differently headed overlapping views, all offsets 0–15
and counts 0, 1, 2, 7, 8, 9, 15, 16, 17, 31, 32, 33, 63, 64, 65 and 255.
Additional rows cover exact final-byte/full-buffer boundaries, nil lists with
non-positive counts and extreme offsets, temporary source ownership, and a view
surviving its owner's growth and release. The indexed predecessor body is
extracted from `74738618`; the candidate body is extracted from the experiment.
All raw accesses are byte-sized; no wide-access alignment claim is made.

Two additional builds, one per backend, share a programme with old/new dispatch
and eleven invalid-range cases. Negative indices, indices at the end, partial
overruns, nil source/destination and maximum signed indices/counts all preserve
abort status 134 and the exact first runtime diagnostic. Addresses in subsequent
backtraces differ and are not compared. No case returns successfully or prints
stdout. This verifies failure identity, not the unobservable partially written
buffer after abort. No build per case or permanent controller was added.

Three independently useful assertions remain on main in the existing strings
suite: Join, Replace and Repeat preserve all byte values 0–255, including NUL
and high bytes. Expected results use ordinary string concatenation. Both
backends separately pass **135 checks against the unchanged production library**
before accepting these tests. They cover previously untested binary copy output;
the existing Join source-release/lifetime check remains. No source optimisation
is accepted merely because the test additions pass.

Preparation diagnostics are retained. The extracted raw helper initially lacked
the required test-side `@unsafe` annotation; an incorrect annotation spelling
was corrected before execution. The invalid-case driver completes all runs and
closing input checks, then its final uppercase `INVALID` marker collides with
the lowercase `invalid/` directory on the case-insensitive filesystem. A separate
finaliser rechecks all recorded statuses, diagnostics and input hashes without
repeating builds/cases. Its first diagnostic-kind check was too narrow for nil
errors and was corrected to require the original nil diagnostic. These are
temporary harness failures, not suppressed compiler regressions.

## Retention and next work

Local evidence is `.bench-work/evidence/strings-byte-copy`. Archives were
independently streamed and verified by per-file size/hash, full extraction
consumption and closing original checks before completed test caches were
removed:

| Archive | Payload files | SHA-256 |
| --- | ---: | --- |
| Focused tests and preparation | 196 | `c06cea4d8901bf6a527cbc060bb1e021213f3e32f1a87c45a800a34fc3636b7d` |
| Self-host rejection and main test gates | 26 | `e4a13f4b60c163b4309e4837854e3e0d00d6e55918d77a830dcc69873a47c65e` |

An older isolated checkout contained roughly 200 MB of duplicate tracked reports
and archives. Its 2,966 ordinary report files were independently archived and
extracted with original hash checks; archive SHA-256
`c8818deedbd2dc64332cb99f3b65e45f24d9dac36a2da63b9798f0aace31e4e1`.
Another 89 archive copies were individually matched to surviving canonical
archives on main, whose complete tar streams were successfully read; closing
hashes match both copies. The per-file canonical archive catalogue accompanies
this report. Only then were report directories excluded from that old checkout
using reversible Git sparse checkout. Source, tests, useful compilers, main
reports and canonical archives remain. Restore excluded paths using Git before
older commands that need them. The initial attempt to recompress those existing
archives hit the disk-budget guard; its incomplete archive was discarded without
removing originals. Work-folder usage after the final gate archive is
2,752,999,424 bytes, below 3 GB. All retention is local, not off-host backup.

Next investigate immutable string access in IndexOf while retaining its existing
short-needle/Horspool search rules and script compatibility. For future amd64,
range validation and copy-loop lowering remain plausible compiler-level ideas,
but must preserve owner lifetimes, overlap, alignment and bounds diagnostics.
No amd64 result or new runtime ABI is established here.
