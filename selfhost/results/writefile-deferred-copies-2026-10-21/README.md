# Defer whole-file payload copies until a short write

Experimental source `ec478e38` changes `os.Writefile` to pass its original
immutable string to the first `WriteStr` call. It creates the byte-list backing
for remaining suffixes only if a short write actually occurs. This removes two
complete payload copies on a complete first write without adding a dependency,
public API or runtime ABI. Short-write iteration and write/progress/close error
precedence retain their existing logic. Main library source is unchanged at
this checkpoint. Whole-compiler RAM screens below show only about 0.25% lower
peak, so the library change remains experimental; the independent tests are kept.

The [preceding allocation audit](../arm64-borrowed-signature-index-2026-10-21/next-leads.md)
identified this as a RAM candidate: a retained historical compiler assembly input
is 47,301,846 bytes, while `Writefile` eagerly copied its entire input into a
byte list and then another string. That is a hypothesis about avoidable live
buffers, not measured compiler peak memory. Assembly joins and retained function
pieces may establish a different overall peak. Current CPU attribution for
`Writefile` is only 0.0438%; do not predict a large compiler speed-up from it.

## Focused correctness

A temporary consolidated fixture extracts the actual old and new `Writefile`
bodies into one programme. A small controlled OpenFile/WriteStr/close layer
forces full and partial writes, immediate/second-write errors, zero/negative
progress and close errors. **4,840 table cases pass on each of direct ARM64 and
LLVM**, comparing full write arguments, emitted bytes, call counts, closing and
returned errors. Inputs include default-empty strings, UTF-8 and every length
one through three over NUL/ASCII/high-byte values; five short-write limits and
eleven error modes reuse the same two executables. Independent assertions verify
open/truncation flags and permissions, exactly-once closing, empty-file behaviour,
error precedence and that the candidate's first call receives the original
string identity. Both runs report zero leaked objects/bytes. Closing source,
fixture, driver and producer hashes pass. No permanent oracle controller is added.

The existing `ospkg` whole-file assertions are grouped into the independently
selectable `testOsWholeFile` function. The large-file fixture now constructs a
9,000-byte all-byte-values payload in one byte list, replacing repeated ASCII
concatenation; its readback assertion checks binary/NUL preservation. One added
assertion covers truncation to a default-empty string. Existing short-string
truncation, successful writing and missing-file checks remain. Both backends
pass the focused family with `mehc test ospkg.meh --run OsWholeFile` and the
candidate stdlib. Closing inputs pass. This reuses an existing fixture and
controller command, adds no permanent test entrypoint, and reduces repeated
setup allocation rather than adding another full file test programme.

Before grouping those assertions, full candidate and unchanged-library `ospkg`
runs both failed exactly the existing signal callback ordering assertion
(`onSignal queues callbacks in registration order`); all file-output assertions
completed without failures. Both full-run logs are preserved. The signal
assertion remains discoverable in the full suite; it was not weakened or fixed
by this change. Its separate failure is not claimed as a candidate pass.

The producer for both focused families is the retained unstripped signature-
index main compiler, SHA-256
`ab717534d209e6b0603c9a379a912f0ff3b8d95b646ad4e121908718a074e193`.
Three-generation self-host verification, resource observations, the decision
to keep library source experimental and verified retention are recorded below.
Raw source/fixture/producer identities, scripts and logs remain in the ignored
work folder.

## Retention and future work

To leave room under the 3 GB work-folder limit, six copied producer binaries from
the preceding completed signature-index phase were independently extracted from
its verified complete archive, SHA-256
`7dccbaa9ef9bdae3fe764d0989d2308417c0a1a22f63e556add3f8a9da3e3cd1`.
Each archived/original hash matched its surviving canonical producer before the
exact duplicate was removed, saving 53,429,280 bytes. Unique normal/unstripped
producers, failed-run evidence, raw measurements and complete archives remain.
Old copied-producer paths require archive restoration before their manifests
can be rerun. This is local retention, not an off-host backup.

For future amd64, avoiding complete immutable-buffer copies at I/O boundaries
is architecture-independent. Preserve platform error and short-write behaviour;
no amd64 or Linux/FreeBSD performance result is established here. Prefix byte
access remains a separate CPU lead. Do not combine it with this memory experiment
or change public syntax-node allocation as part of file output.

## Self-host and exploratory RAM screen

Three fresh static generations pass with generic ARM64/neon, optimisation level
2, one worker/shard and one consistent active cache pathname. Both first/second
and second/third normalised images match; the third generation passes the
frontend fixture. Closing source/tool/producer/revision guards pass. The normal
candidate producer is **8,904,944 bytes**, identical in size to the immediate
signature-index predecessor, SHA-256
`2f757d5b21939128ffdcf0b7b7c4159dbd36511f17d526afd8c64b9e4da2fbf3`.
Self-host durations are diagnostic, not throughput evidence.

Two fresh-dependency-cache profiles and two warm-dependency-cache kernel
observations use the matching normal predecessor/candidate producers, the same
frozen candidate compiler/stdlib input, generic/neon/balanced/full static output
and one worker/shard. Each role uses the same active cache/output pathnames;
warm observations reuse their own verified fresh-profile caches. The native
read-only kernel-peak observer and periodic subtree observer reuse validated
source identities and pass fresh calibration controls. No concurrent build or
benchmark ran. These four builds are exploratory resource diagnostics, not an
ordinary timing cohort.

| Cache policy | Predecessor root kernel peak bytes | Candidate root kernel peak bytes | Observed reduction |
| --- | ---: | ---: | ---: |
| Fresh dependencies | 890,634,240 | 888,455,168 | 2,179,072 bytes / 0.2447% |
| Warm dependencies | 841,973,760 | 839,794,688 | 2,179,072 bytes / 0.2588% |

Kernel maximum physical footprints are 882,721,728/880,542,656 bytes fresh and
834,520,000/832,324,496 warm. All four root kernel maxima equal native wait4 job
maxima; raw counts and monotonic peaks are verified. Periodic samples miss spikes
and must not be used to claim larger savings. No heap-byte/allocation-volume
measurement is available. Fresh-profile output sizes are 8,922,256 bytes and
loaded sections 8,691,971 bytes for both producers. Both roles compile the same
new stdlib input; this is code-generator equivalence, not a comparison of old/new
stdlib programme layouts. Warm outputs match the already checked fresh outputs.
All recorded source/tool/producer/revision/output guards pass.

Fresh diagnostic walls are 58.74/62.04 seconds; traced direct emission is
24.010/25.297 seconds. Warm traced emission is 23.656/26.337 seconds. These
observer/tracing runs do not establish an ordinary compiler speed regression or
gain; no alternating throughput pairs were run for this variant. Reducing two
transient I/O copies did not remove the dominant whole-compiler peak in this
screen. Other assembly materialisation/lifetime costs remain plausible leads.

## Disposition and independently retained tests

**Leave library source `ec478e38` experimental.** The observed whole-compiler
peak reductions are only about 0.25%, below the stronger memory improvements
being sought. No general large-writer RAM/runtime benefit is claimed without a
separate programme measurement. No seven-pair acceptance cohort, thirteen-
workload performance suite or source promotion follows from this screen.

Keep only the independent test improvement on main as **`b5ca5d4e`**. Both direct
ARM64 and LLVM run the regrouped whole-file family successfully against main's
unchanged library, with closing fixture/library/producer/driver identity checks.
The main test file exactly matches the validated experimental test file. The
runtime signal-order failure remains separately recorded; the full suite still
contains its assertion. No production `os.Writefile` code changed on main.

The original failing pre-grouping whole-family fixture was reconstructed from
its recorded parent plus the exact binary/empty-row edits, then verified against
its original input SHA-256 before retention. Its exact bytes are preserved as
`real-files/failed-ospkg-fixture.meh`; restore those bytes before reusing the
original failed-run input manifest. The grouped fixture and candidate patch are
also preserved. Failed results are not relabelled as passes.

The next bounded experiment should start from current main, with the original
library implementation, and measure compiler-private assembly-buffer lifetime.
In particular, `sourcePieces` remains live after its join, and finalisation
creates additional complete-source buffers. Do not combine this deferred-write
variant with that experiment, infer exact saved bytes from source size, or
change public syntax-node construction.

## Verified retention

Two additional exact historical assembly copies were independently extracted
from complete cache-hash archive
`e02866b5ef948de7591d46d9024e21eaf8c122617508eb61eff9c0222ba754f1`.
Each original/extracted copy matches the retained canonical
`assembler-check/input.s` SHA-256
`7887f4fbfeae4035c69988578044dc6dccb0fe36ccfb046e2b660dd9999c8fa8`.
Only the two duplicate copies and verification extraction were removed, saving
94,603,692 bytes. The canonical assembly, complete archive, controls and raw
measurements remain. Old copied assembly paths require restoration before reuse.

The complete deferred-write archive contains **316 payload files**. Independent
extraction, every payload hash and closing originals checks pass, SHA-256
`631f524d70fc7b7db0e72d84df166da3e9488e1a0bea43239a95a335fe1187e8`.
Only then were thirteen completed dependency caches and the verification
extraction removed. Compiler images, exact failed fixtures/results, controls,
measurements and complete archives remain locally. Recorded extraction use was
2,900,872 KiB (about 2.971 GB), under 3 GB; after cleanup it is 2,687,152 KiB.
Derived summary tables can be regenerated from the retained raw rows. Archived
cache paths require restoration before rerunning their manifests. This is local
retention, not an off-host backup.

The later assembly-piece lifetime experiment removed additional exact copied
images only after independent extraction from the complete archive and matching
both originals and surviving canonical images. Per-file aliases are recorded in
its retention table. No unique useful normal/unstripped producer or sole output
was removed; restore copied paths before rerunning their original manifests.
