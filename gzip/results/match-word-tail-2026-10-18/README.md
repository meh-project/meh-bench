# Compare bounded match tails a word at a time

Both raw match-length helpers now compare complete eight-byte words before
their existing byte tail. The 64-byte unrolled path stays in place. The new
loop also handles distances below eight: both ranges already contain input
bytes, so overlapping reads are valid. Each word ends within the supplied
limit; fewer than eight remaining bytes use the checked scalar path.
Match lengths, compression decisions and output bytes are unchanged.

Apple M1 Max, Darwin/arm64, macOS 26.7.1. Both native executables use the same
verified global-isolation compiler, `-O2`, full static runtime/stdlib and one
private stdlib path. Baseline includes the preceding sampling-window change;
candidate differs only in the two seven-line match loops. The private final
stdlib matches production exactly. Compiler inputs and final measured binary
hashes match their recorded identities.

The first cohort has fifteen alternating pairs on the four existing internal
inputs and fourteen pinned corpus files. Corpus medians change by -2.6% to
+1.7%; internal medians stay within 0.8%. A second cohort has fifty-one
alternating pairs on four short repeating patterns and four selected inputs:

| Input | Baseline ms | Candidate ms | Change |
| --- | ---: | ---: | ---: |
| 8 MB repeating `A` | 116.376 | 92.108 | -20.9% |
| 8 MB repeating `ABC` | 116.934 | 92.662 | -20.8% |
| 8 MB repeating `ABCDE` | 118.169 | 93.665 | -20.7% |
| 8 MB repeating `ABCDEFG` | 116.718 | 92.546 | -20.7% |
| Canterbury fax bitmap, `ptt5` | 19.091 | 18.219 | -4.6% |
| Canterbury spreadsheet, `kennedy.xls` | 60.833 | 61.174 | +0.6% |
| Canterbury technical text, `lcet10.txt` | 31.358 | 31.327 | -0.1% |
| 8 MB deterministic random | 31.486 | 31.517 | +0.1% |

Every input has two warmups per variant. All ordinary timings run after agent
builds/tests finish, with no profiling or diagnostics. Timers are the existing
fixture's codec-operation nanoseconds, excluding input loading/output writes.
Every output hash matches across variants and repeats. System gzip independently
decodes both variants to the exact original bytes. The fourteen pinned corpus
hashes pass. The four synthetic inputs are exactly 8,000,000 bytes and have
their generation script and hashes retained; their gains are not general gzip
speed claims.

Median process peak RSS is 16 KiB lower on every measured input in both
cohorts. Neither working-buffer allocation nor class layout changes, and both
native executables remain 272,544 bytes. This one-page process observation
does not establish a codec-workspace saving or attribute the pages.

The pilot's random-input p95 rises from 32.939 to 46.432 ms. Its longer check
gives 33.079 / 33.097 ms, so that initial tail observation does not repeat.
Nearest-rank p95 is the maximum at fifteen repeats and sample 49 at 51.
All initial samples are retained, including outliers.

The pilot's `alice29.txt` p95 is 18.442 / 22.513 ms. A final 51-pair check,
after verification builds finish, gives median 13.072 / 13.113 ms (+0.3%) and
p95 13.469 / 13.817 ms (+2.6%). That initial large tail gap does not repeat;
the small remaining difference is recorded rather than discarded. The three
cohorts contain 1,458 timed executions and 108 validated warmups in total.

The permanent test extracts both production helpers. Each backend checks
10,341 cases: every limit from zero through 258 at nineteen distances, all
possible mismatches of a 258-byte match, non-zero offsets, every alignment,
overlapping reads and full-window distances 32,767/32,768. Short inputs end at
an inaccessible page; full-window distances use ordinary storage because the
shared guard helper deliberately bounds mappings to half a page.

Both native and LLVM pass the integrated matcher/sampler checks, gzip
differential, existing guarded-tail and maximum-length regressions, Huffman,
system gzip/tar and streaming suites against the final checkout sources.

Raw sample/summary tables retain nanoseconds and process peak bytes.
`evidence.tar.gz` retains commands, drivers, source patch/snapshots, identities
and verification logs. Binaries, full stdlib copies and caches are omitted.
This phase makes no LLVM timing or Linux execution claim and changes no
compiler/runtime/frozen sources, installed toolchain, version or tag.
