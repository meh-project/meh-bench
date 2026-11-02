# Compare suffix bytes without temporary lists

Status: all promotion gates pass for source checkpoint `d481953f`, based on
main `b6b68068`. Promoted unchanged to main as `ce812354`.

The calibrated predecessor CPU profile attributed 25.98% inclusive root-compiler
weight to `strings.HasSuffix`, overlapping its callers. Source inspection found
two `strbytes` allocations and copies per call. The experiment compares existing
string bytes directly, checks the pattern length before calculating its start,
and preserves byte semantics and the public API. `HasPrefix` is unchanged.
No backend lowering, allocator limits, floating-point behaviour or runtime ABI
changes. Standard-library source content provides normal cache invalidation.

The complete existing strings family passed **129 checks on each of direct
ARM64 and LLVM**, using full-static dependencies so the modified library body
was tested. Source, producer, driver, revision and worktree closing guards pass.
The producer is the verified main cache-20 reference, SHA-256
`0715bb47a6125f65057c344b103df94857b65eba5484b52e1a2849bc6f57bfbe`.

Test inventory: one parameterised helper replaces four prefix/suffix assertions
with seventeen labelled rows (34 assertions). The original cases remain. New
coverage includes empty/default-nil values, empty/equal/longer patterns, partial
case mismatches, UTF-8 byte offsets, embedded/interior NULs and arbitrary high
bytes. No fixture file, entrypoint or duplicate suite build was added. The
unchanged prefix provides a control within the same existing family.

The focused archive has 13 payload files; every checksum passed after independent
extraction. Completed test caches and the extraction copy were removed. Archive
SHA-256: `8edae2d4bd217157b25ed97c12248c5a79c5f2654df5f0be2cd2746a8342b176`.
It remains locally in `.bench-work/evidence/strings-suffix-no-copy/`.

The candidate subsequently passed three fresh static self-host generations with
generic ARM64/neon and one worker/shard. Fresh cache contents used one fixed
active pathname. The first generation retained symbols solely for code inspection;
the second and third used the normal harness stripping policy and matched after
normalisation. Scoped disassembly shows byte loads and no `strBytes` call in
`HasSuffix`; the unchanged `HasPrefix` body retains its allocation-call control.
Closing source, producer, driver, revision and worktree guards pass.

The retained third-generation producer is 8,904,784 bytes, SHA-256
`0efdc4a3e1b560786495c8a35a73a27d0bc37003751b05f6dc73db348c2146ed`.
The self-host archive has 20 payload files, independently extracted and checked,
SHA-256 `d1e986a3eebe8b724598aeda08f7c9c4161b08f8e244326b473cbe9922db8898`.
Completed generation caches and inspection/duplicate images were removed; the
scoped disassembly remains in the archive. Generation timings are not ordinary
throughput samples. Seven alternating whole-compiler pairs subsequently passed below.

## Seven whole-compiler pairs

Both verified producers compiled the same frozen candidate compiler and standard
library input, using generic ARM64/neon, balanced optimisation, full static
runtime/stdlib and one worker/shard. Each retained independent dependency-cache
contents at one shared active pathname. All sixteen outputs matched after Mach-O
normalisation; runtime objects repeated within each role and matched across roles
after the existing wrapper-filename normalisation. Closing source, tool,
producer, revision and worktree guards passed. No profiling or other benchmark
ran concurrently.

| Pair | Predecessor seconds | Candidate seconds |
| --- | ---: | ---: |
| 1 | 80.39 | 56.88 |
| 2 | 81.02 | 57.36 |
| 3 | 80.85 | 57.69 |
| 4 | 81.06 | 59.17 |
| 5 | 81.42 | 57.83 |
| 6 | 80.10 | 57.31 |
| 7 | 79.97 | 57.41 |

The median paired wall-time reduction is **28.646%**, with a paired bootstrap
95% interval of **28.211–29.203%** (10,000 resamples, seed 20261019). Separate
wall-time medians are 80.85 and 57.41 seconds. The existing archived analysis
helper was recovered and its SHA-256 verified before reuse.

Median job peak RSS is **841,465,856 bytes (802.5 MiB) for both roles**. Individual
warm observations differ by at most one 16 KiB page. This demonstrates no
meaningful peak-RAM reduction. Every compiler output is **8,922,096 bytes**.
Job RSS is distinct from sampled root/process-tree RSS and live heap bytes.

Initial fresh dependency-cache observations are recorded separately: 91.28 and
68.54 seconds, with job RSS 890,142,720 and 890,175,488 bytes. Filesystem caches
were retained; these are not physical-cold measurements.

The compiler-measurement archive contains 180 payload files, independently
extracted and checksum-verified. SHA-256:
`beb55e9b378f992d259adfef69ff1273646362965bfc2668247846cab88370e9`.
Completed dependency caches, copied producers and duplicate outputs were removed
after verification. Canonical input producers and one full-runtime output remain
local. Raw samples and the paired summary accompany this report.

For future amd64, remove unnecessary allocations from compiler metadata queries
before introducing target-specific caches or instruction patterns. This same
library algorithm is architecture independent; no measured amd64 benefit is
established by ARM64 testing.

## Programme controls and confirmation

All 13 fixtures passed fresh preparation for the predecessor direct compiler,
candidate direct compiler and LLVM. Seven rotating samples of five executions
gave 1,365 successful executions. All thirteen direct predecessor/candidate
images are byte-identical, including their instructions, sections and frames.
The same candidate library/input source was compiled by all producers: this
controls generated programme output, rather than measuring the old/new suffix
algorithm. Individual results accompany this report; no aggregate hides flags.

| Workload | Initial paired runtime change | Direct image bytes |
| --- | ---: | ---: |
| aggregate_calls | +0.048% | 119232 |
| float_math | -0.385% | 119184 |
| hot_loop | +0.001% | 119184 |
| interface_dispatch | +1.070% | 119280 |
| numeric_arrays | -0.586% | 119232 |
| numeric_calls | +0.082% | 119296 |
| numeric_maps | +1.030% | 119296 |
| ownership_allocations | +0.169% | 119328 |
| parse_records | +1.018% | 119344 |
| register_pressure | +1.642% | 119248 |
| string_scan | +0.965% | 119232 |
| syntax_tool | +0.167% | 371424 |
| width_branches | -0.173% | 119184 |

The four initial changes above +1% received fifteen alternating pairs, twenty
executions per role/pair, reusing the verified identical images (2,400 further
successful executions). Every confirmation interval includes zero:

| Workload | Confirmation paired change | 95% paired bootstrap interval |
| --- | ---: | ---: |
| interface_dispatch | +0.043% | -0.086% to +0.429% |
| numeric_maps | +0.456% | -1.087% to +1.977% |
| parse_records | -0.090% | -0.974% to +0.305% |
| register_pressure | +0.197% | -0.543% to +1.017% |

Separate standalone programme-RSS observations range from 1,490,944 to 1,900,544
bytes for each direct role, and 1,736,704 to 2,260,992 for LLVM. These are one
observation per image, not evidence of a programme-memory improvement. The
ownership fixture differs by one 16 KiB page between identical direct images.
RSS columns in the runtime batch tables include the batch shell and must not
be presented as standalone programme RSS.

Supplemental algorithm diagnostics place the exact old/new suffix bodies in
one image. Seven alternating pairs cover short, empty, overlong, long matching,
early/late mismatch and long-value/short-pattern cases, independently for direct
static, LLVM static and LLVM dynamic dependencies. All 294 observations and
42 warm-ups passed expected results and source/producer/dependency identities.
All 21 median comparisons improved. Long matching/late-mismatch cases improve
by about 85% direct, 67% LLVM static and 56% LLVM dynamic. Process startup and
data preparation are included; these are kernels, not application forecasts.
No kernel RSS was measured. Failed diagnostic setup commands remain archived.

## Separate profiling observations

The process-tree observer passed its existing subtree, exclusion, missing-root
and component controls before reuse. Phase tracing and nominal 50 ms memory
sampling ran separately from throughput measurements, on fresh dependency
caches. Observer overhead makes actual sampling intervals longer. Both outputs
passed semantics and normalised equivalence: 8,922,096 file bytes and 8,691,864
loaded-section bytes. Normal self-host producer sizes above use a different
runtime telemetry policy and must not be substituted for these outputs.

| Diagnostic | Predecessor | Candidate |
| --- | ---: | ---: |
| Wall seconds with observers | 95.47 | 70.17 |
| Job peak RSS bytes | 890159104 | 890159104 |
| Sampled root peak RSS bytes | 840663040 | 795525120 |
| Sampled process-tree peak RSS bytes | 979714048 | 993689600 |
| Reachability seconds | 18.671 | 6.581 |
| Validation seconds | 2.950 | 1.196 |
| Direct emission seconds | 45.929 | 34.387 |
| External assembler seconds | 6.142 | 5.989 |

Single-run sampled root and tree peaks move in opposite directions; snapshots
can miss peaks and summing processes can recount shared pages. Together with
equal job peaks and unchanged ordinary warm job RSS, these do not establish a
RAM benefit or a material RAM regression. Live heap bytes/allocation volume
remain unavailable: the compiler exits before telemetry shutdown. Phase spans
can overlap; the raw phase summaries retain gaps and exclusive/inclusive labels.
Direct emission remains the largest measured phase after this improvement.

## Retention and disposition

Three further archives were independently extracted and every payload hash
checked before completed caches and copied compiler images were removed:

| Archive | Payload files | SHA-256 |
| --- | ---: | --- |
| programme-evidence | 3794 | `8503762d705ae1bff24258ceb208c83792c1bb066fd41b2ffa1b414d1b1808a3` |
| suffix-kernel-evidence | 697 | `dcba56d570853336ccff8e9867f97a70c4a60758057d8dbf7c2d09c804a6e4cf` |
| profile-evidence | 47 | `a7b1e7c4f024369ad362934625506361522cbb6b64b50d66ec2131e9bc8c99bf` |

The initial programme archive check caught a self-referential file-list checksum;
the archive selection was corrected and rebuilt from intact originals. Final
verification passed. Programme images remain locally as well as inside the
archive. The ignored work folder is about 404 MB, below the 3 GB guardrail;
local retention is not an off-host backup.

Promote the exact two-file source change: correctness, three-generation
self-hosting, compiler throughput, output equivalence and programme controls
pass. The measured benefit is compiler time; peak memory and output size are
unchanged. No new runtime/linker claim follows from this static experiment.

The fresh main promotion build passed the existing frontend reachability
fixture and the complete strings family (129 checks). Its compiled sources
match the verified experiment exactly; source/producer/revision closing guards
pass. The optimised, unstripped compiler is retained for subsequent CPU
profiling: 9,684,320 bytes, SHA-256
`f1ef514320944bdc3510f0c5db97cdb5769dec45d99bf520e741722f13758f8b`.
Symbols explain why this inspection image differs from the normally stripped
sizes above; it is not a new size measurement under the ordinary build policy.
The initial driver incorrectly used `build` on the test-only strings source,
producing an archive; the corrected `test` command passed. Both logs remain.
The promotion archive contains 17 payload files, independently extracted and
verified, SHA-256
`158d4e00d288e1ce8674d61949a88bac5d42d13b2a64e76ffa1883b2e571857a`.
Completed caches were then removed. No installed compiler was replaced.
