# ARM64 return cleanup sharing

Storage status: the historical temporary raw archives and images are now missing;
see the [retention notice](../evidence-retention-2026-10-21.md). Committed source,
result tables and verification receipts remain available. Archive verification
below describes the checks performed before that loss.

Promoted to main after the validation below, using the exact compiler/std/test
sources from experimental commit `724702f5`. The preceding
assembly audit found 13,517 static string-release call sites in the direct
compiler's `arm64ExprValue` body. Function-wide cleanup was emitted at every
return. This step shares equivalent cleanup tails while preserving their runtime
operations, rather than trying to infer that references need no cleanup.

The first tail remains in place and gets a function-local label. Later equivalent
returns run their own defers and branch to it. Cleanup slot types, result storage
and cancellation registration are fixed before emitting the function; the cache
key distinguishes the ordered active pool slots, burst depth and epilogue.
Storage is released after each function. Frame analysis sees the resulting CFG
and retains its existing 64-local and 8,192-operation allocator limits.

Debug, sanitiser, profiling-symbol and legacy modes retain the original path.
Balanced, size and Cortex-A76 controls exercise sharing. Generic ARM64 remains
the default; no hardware performance claim is made for Cortex-A76. The backend
cache revision advances from 18 to 19. No public ABI, runtime state layout,
arithmetic selection, floating-point arithmetic or ownership effect analysis
changes. The dynamic stdlib import-selection defect remains separate and unfixed.

## Initial correctness evidence

The candidate was built with the preserved cache18 compiler. The existing
main-return-status family passes both LLVM and direct output, including its
integer/void/top-level cases, coroutine returns at one and four workers and new
owned-string/defer-order/nested-pool return paths. A scoped disassembly oracle
checks that the multi-return string helper contains one return instruction.
There is no new permanent test entry point or standalone fixture.

The family previously rebuilt the same three coroutine images for each of two
runtime worker settings on each backend. It now builds each once and runs that
same image under both worker settings: 28 builds become 22, with the same runtime
rows. Worker selection is applied when running these images; it does not change
any compiler argument in this family. Separate worker-specific compilation tests
were not removed.

All ten object-policy controls pass. None, debug, DWARF, ASan, UBSan,
profiling-symbol and legacy output preserve identical executable code bytes to
the predecessor. Balanced fixture code is 4,192 versus 3,688 bytes; size policy
is 4,148 versus 3,664. These are focused fixture sizes, not whole-program speed
or memory results. Cortex-A76 output passes its functional object control.

Three fresh static-library self-host generations pass at a consistent active
stage-cache pathname, with fresh contents each time. Normalised second and third
images match. Compiler/std source, producer, driver, revision and worktree guards
pass. The first candidate build initially rejected an invalid nil assignment to
a map; the corrected implementation uses an empty map, and the failing build is
preserved. The focused marker's initial uppercase pathname collided with its
lowercase directory on the case-insensitive filesystem; the actual focused test
logs and policy results are retained independently, with a corrected success
marker inside that directory. The recorded self-host driver is preserved.

All three generated images are 8,904,784 bytes. The preserved predecessor's
static self-host image is 11,596,544 bytes, but these are different source/path
contexts. This observation is not the controlled same-input size, compilation
speed or RAM comparison. The 106/104/103-second generation observations are
correctness-run timings with fresh dependency caches, not warm throughput data.

The initial evidence archive has 97 payload files; it was extracted separately
and every checksum passed. Compiler images and caches are omitted, with image
sizes and hashes retained.

- Archive: `initial-evidence.tgz`, 111,965 bytes, retained outside Git.
- SHA256: `f601b43c6facf15f22531f249c1b1288bc01fad2b9a625a0acf7191707bf5647`.

## Controlled compiler builds and broader correctness

Seven alternating warm pairs passed the existing self-host comparison harness,
including closing source, producer, driver, tool and worktree guards. Both
producers compiled the same frozen experimental compiler/std sources, using
generic ARM64, the neon pipeline, balanced optimisation, full static libraries
and full runtime. Compilation was serial with one compiler worker and one LLVM
shard, at the same active output/cache pathname with separate per-builder
dependency contents. Ordinary timings had no profiling or memory sampler.

[All seven pairs](compiler-result-table.md) and the [raw observations](compiler-samples.tsv)
are retained. Median paired wall time fell 10.468% (bootstrap 95% interval:
10.287–10.628% reduction); the separate wall-time medians were 89.72 and 80.39
seconds. Median paired peak RSS fell 9.130%, from 883.0 to 802.4 MiB.
RSS is the macOS job high-water observation, not heap allocation or summed
process-tree memory. The generated compiler was repeatably 11,613,872 versus
8,922,096 bytes: 23.177% smaller. Each generated image passed the harness's
frontend check; initial images also compiled and ran its coroutine smoke fixture.
Normalised images and runtime object identities passed their repeatability guards.

The two initial fresh dependency-cache observations are separate: baseline
101.79 seconds / 973,094,912 bytes peak RSS; candidate 91.48 seconds /
890,093,568 bytes. These are not physical cold-cache measurements.

All thirteen broader correctness families passed: branches and scalar semantics,
allocation/frame analysis, UBSan, ASan, LLVM and direct shared C ABI, interface
library ABI, closure adapters, profile callbacks, coroutine calls, lexical scopes,
stack growth/migration/cancellation and gzip controls. Existing coroutine checks
cover both backends and one/four workers. Sandbox-restricted resource counters
in those correctness checks are not used as memory evidence; the ordinary
comparison ran with working resource counters.

The measurement and broader-correctness archive contains 234 payload files,
independently extracted and checksum-verified. Caches and executable/archive
binaries are omitted, with recorded identities retained. An initial archive
script attempt rejected an empty file; the corrected reader handles it.

- Archive: `measurement-evidence.tgz`, 402,705 bytes, retained outside Git.
- SHA256: `1d58b54e0dfc8560aa7512779f17c6817b3ef82a9ba4b3c7e7a9ea8865dea47b`.

## Thirteen-workload runtime cohort

All 39 fresh fixture/backend preparations passed: candidate direct, predecessor
direct and matching candidate LLVM. Source/compiler/fixture identities were
recorded before seven rotating samples of five programme executions per sample.
All 1,365 executions passed their status, expected-output and empty-stderr checks;
all closing source, revision, worktree, producer, executable and tool guards pass.
Phase traces and preparation resource observations remain separate from ordinary
runtime measurements and the compiler throughput cohort.

The [individual results](programme-result-table.md),
[paired summaries](programme-paired-summary.tsv), [raw timings](programme-timings.tsv)
and [static sizes](programme-static-sizes.tsv) retain every workload and the LLVM
reference. Positive time changes mean slower. These are independent workload
comparisons, not an aggregate speedup claim.

`syntax_tool` text shrinks from 326,172 to 293,592 bytes; its file shrinks from
404,464 to 371,424 bytes. `parse_records` saves 96 text bytes without changing
file size. Their runtime intervals include zero. The other eleven have matching
disassembly after removing only the image pathname header; ten are also
byte-identical whole images. `interface_dispatch` differs outside the displayed
instructions. No generated-code speed claim is justified for unchanged images.

The seven-sample intervals for `aggregate_calls` (+0.146%) and `numeric_arrays`
(+0.950%) lie above zero despite byte-identical executables. A separate fifteen-pair
confirmation is prepared for both, plus the two changed-code workloads. These
observations remain unresolved; neither a release acceptance nor a causal
regression claim follows from this cohort. Other positive medians and negative
observations remain individually visible in the table; do not average them away
or claim wins for unchanged code.

The runtime batch RSS column includes the batch shell's high-water observation.
Standalone programme RSS, heap measurements, loaded-region/stack accounting and
separate compiler profiling remain distinct outstanding evidence.

The programme archive has 2,626 payload files, independently extracted and
checksum-verified. Raw observations, phase traces, section/disassembly inventories,
fixtures, drivers and identity guards are included. Caches and executable/archive
binaries are omitted, with recorded identities retained.

- Archive: `programme-evidence.tgz`, 9,832,952 bytes, retained outside Git.
- SHA256: `7ee86a1ad5b044047a68c70d9682935e74092fc77c1f45fa8d707f87f2d7f514`.

## Independent fifteen-pair runtime confirmation

Eight images were copied byte-for-byte from the validated original cohort after
all five original identity manifests passed. The private existing-harness copy
changes only its source binding and accepted direct-only backend order; the
summary copy permits two roles and reports LLVM unavailable. Four workloads use
fifteen strictly alternating pairs of twenty executions per role/sample, after
eight warm validation runs. All 2,400 timed executions pass semantic checks;
pair order and all original/reused input, producer, tool, source, revision and
worktree closing guards pass. This cohort is not pooled with the first seven.

| Workload | Paired time change | Bootstrap 95% interval |
| --- | ---: | ---: |
| aggregate_calls | +0.791% | [+0.702%, +0.891%] |
| numeric_arrays | +0.070% | [−0.088%, +0.205%] |
| parse_records | −0.251% | [−0.531%, +0.540%] |
| syntax_tool | −0.344% | [−0.679%, −0.012%] |

Numeric arrays' apparent slowdown is not confirmed. Record parsing is unresolved
at this scale. Syntax tooling has a small improvement in this independent cohort,
not the clearly larger programme speed gain needed to motivate its own change.
Aggregate calls retains a positive timing interval despite byte-identical input
executables. A bounded same-executable-path control is the next measurement
check; do not attribute that timing difference to generated code. The original
observation remains recorded rather than being removed from the results.

[Summary](runtime-confirmation-summary.tsv) and
[raw observations](runtime-confirmation-timings.tsv) are retained. The confirmation
archive has 1,102 payloads, independently extracted and checksum-verified, with
binary/cache payloads omitted and identities preserved.

- Archive: `confirmation-evidence.tgz`, 134,926 bytes, retained outside Git.
- SHA256: `04cdd5110b0af3e94356c5a389515b1132c46a5e80298f994c84947044616fc6`.

## Same-path control and standalone programme resources

The aggregate-call control preserves both original images and their byte identity,
but executes the exact baseline image pathname for both role labels in all timed
samples. Fifteen alternating label pairs of twenty executions pass, with all
status/output, input, producer, tool, revision and working-tree guards. Its
[paired result](same-path-control-summary.tsv) is −0.067% with bootstrap interval
[−0.171%, −0.017%]. This is a same-programme control, not a compiler speedup.
It demonstrates that a non-zero interval alone cannot establish a compiler
effect. The original +0.791% cross-path observation stays visible; its executable
bytes are identical, so generated code cannot explain it. File identity, launch
layout and measurement variation are possible influences, not established causes.
No further sub-1% investigation is justified here.

The first control preparation stopped because its adaptation guard matched three
`work/program` occurrences, including prepare-mode code. It made no timed run.
The corrected guard selects the sole runtime invocation. Failed preflight logs,
the adapted runner and its exact successful input identities are retained.

All 39 [standalone RSS observations](programme-rss.tsv) pass semantic and identity
checks. There is no batch shell in the measured process. Direct candidate RSS
ranges from 1,490,944 to 1,916,928 bytes; predecessor observations range from
1,507,328 to 1,916,928. Syntax tooling is 1,769,472 versus 1,802,240 bytes, a
two-page difference in single observations, not a demonstrated memory gain.
RSS includes the runtime and stacks; live heap bytes and allocation volume remain
unavailable. Do not substitute batch-shell RSS for these programme observations.

The existing static-inventory helper's 23 stack/boundary/unwind controls pass.
It reuses the 39 linked executables without builds or programme execution.
Every text instruction is assigned once to a linker-start region, or explicitly
labelled coarser compact-unwind region where linker starts are unavailable.
[Region summaries](programme-stack-regions.tsv) retain both reference backends.
Candidate and predecessor have equal region counts, maximum textual constant SP
decrement sums and other SP-write counts on every workload. Syntax tooling's
maximum sum remains 704 bytes. These are static region inventories, not exact
source-function frames, maximum live stack, recursion depth or heap accounting.
Raw section inventories remain in the programme archive; file bytes, section
bytes, stack information and programme RSS are reported separately.

The resource archive contains 704 payloads, independently extracted and
checksum-verified. It includes the same-path control, failed setup preflight,
standalone RSS and linked-image inventories; caches and binaries are omitted,
with identities preserved.

- Archive: `resource-evidence.tgz`, 9,887,031 bytes, retained outside Git.
- SHA256: `94c481897336595225524bb6ae426388f538c7fe29f4bdbc1debd6439d9e3769`.

## Separate compiler phase and process-tree memory observations

Two fresh-cache diagnostic builds compile the same frozen source as the ordinary
comparison, at one consistent active output/cache pathname. Phase tracing and
the existing owned-process observer run only here. Observer accounting controls,
both generated compiler frontend checks and closing source/producer/tool/revision/
worktree guards pass. These two observations are not throughput samples.

| Observation | Predecessor | Candidate |
| --- | ---: | ---: |
| Diagnostic wall time | 106.71 s | 94.61 s |
| Reported job high-water RSS | 973,062,144 B | 890,077,184 B |
| Sampled compiler peak RSS | 885,735,424 B | 840,613,888 B |
| Sampled process-tree peak RSS | 1,118,044,160 B | 974,929,920 B |
| Samples | 1,004 | 902 |
| Generated executable | 11,613,872 B | 8,922,096 B |
| Allocated section-size sum | 11,361,316 B | 8,689,636 B |
| Target reachability | 18.354 s | 18.375 s |
| Target validation | 2.892 s | 2.923 s |
| Target direct emission | 53.937 s | 45.198 s |
| Target assembly | 7.973 s | 6.024 s |

The largest observed reductions occur in direct emission and assembly. The
candidate still spends about 45 seconds in emission and 18 seconds in
reachability in this diagnostic, making those the next profiling targets.
These phase observations suggest where the ordinary measured savings arise;
they do not establish repeated per-phase speedup percentages. Inclusive nested
spans must not be added to exclusive totals. The phase clock uses wall-clock
timestamps and is not monotonic; no backwards jump was detected in these traces.

[Compiler phase costs](compiler-phase-costs.tsv),
[all 39 workload preparation phase costs](programme-phase-costs.tsv) and the
[resource summary](compiler-profile-summary.tsv) are retained separately from
the ordinary cohorts. Workload preparation includes tracing and fresh dependency
work; it is not ordinary workload compilation acceptance evidence.

The observer sleeps nominally 50 ms plus process-table/command overhead; actual
intervals and owned subtree records are retained. Sampling can miss peaks and
tree sums can count shared pages repeatedly. The reported job high-water may
belong to a descendant, so it is not relabelled compiler RSS. Root compiler and
whole process-tree figures remain distinct. Heap byte counts and allocation
volume remain unavailable; allocator event counters are disabled because the
build exits before telemetry shutdown and partial counters would not measure
live heap bytes. Static section-size sums are not resident-page observations.

The diagnostic archive has 94 payloads, independently extracted and checksum-
verified. Raw phase traces, owned-process samples, observer controls, sections,
generated compiler checks and identity guards are retained. Binary and cache
payloads are omitted, with recorded image identities preserved.

- Archive: `profile-evidence.tgz`, 94,865 bytes, retained outside Git.
- SHA256: `b5b8056d72d6ff014aa12abc8934be48a0c9fb08860f6568b11dcf13d7c1fc34`.

## Promotion disposition

Promote this bounded change: seven controlled compiler pairs demonstrate a
10.468% build-time reduction, 9.130% lower peak job RSS and 23.177% smaller
compiler output. Correctness, policy gates, three-generation static self-host,
individual programme comparisons and separate resource/profile checks pass.
Generic ARM64, compact data layout, public/runtime ABI, allocation limits and
floating-point lowering retain their existing policies. No general programme
speedup or heap-byte reduction is claimed. The identical-image aggregate-call
observation remains recorded; the same-path control shows why a timing interval
alone is insufficient to attribute it to changed code.

The final source review checks that tail sharing occurs after each return's
defers, distinguishes ordered pool slots/burst depth/epilogue, uses fixed cleanup
slot/result/cancellation inventories, and is released per function before later
passes can reuse stale frame facts. All sanitiser modes disable the machine
pipeline through the existing shared policy gate.

Applying the exact validated sources to main gives an empty source-equivalence
diff against `724702f5`. A fresh full-static main build is 8,922,096 bytes and
passes the frontend fixture plus the complete existing return-status family on
both backends. Closing source, producer, driver, revision and worktree guards
pass. The initial test invocation omitted its required stdlib argument and
stopped before running tests; the corrected invocation reused the successful
compiler build. The prior full correctness and three-generation fixpoint verify
this same source step, so they were not rebuilt solely for promotion.

The promotion archive has 61 payloads, independently extracted and checksum-
verified. It retains both invocation records, source equivalence, build/test logs,
identity guards and the generated image's hash/size, omitting caches/binaries.
No installed or root compiler image was replaced. Promotion of this source step
does not mark the broader optimisation programme or a release candidate complete.

- Archive: `promotion-evidence.tgz`, 96,037 bytes, retained outside Git.
- SHA256: `6a8961740e122e032cb792b4915c985d8fac5c1d26ab6e44287072fa6372669e`.

The [calibrated baseline CPU analysis](../arm64-cpu-profile-2026-10-21/README.md)
identifies repeated string/container and type lookup work for the next bounded
experiment. The self-contained native-build migration remains a separate
[remaining work](../../../../meh/TODO.md).

Future amd64 idea: share equivalent lowered cleanup/return blocks in the
compiler, under independently checked result-register, stack, unwind,
callee-saved-register and coroutine rules. Keep this out of the architecture
encoder/decoder module. Branch reachability and layout need target-specific
validation. No amd64 implementation or performance claim is made.
