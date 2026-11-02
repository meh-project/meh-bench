# Avoid temporary qualified-name strings in declared-type lookup

Status: source experiment `db529165`, based on main `15f5030e`, promoted unchanged
to main as `6473eecd`. All correctness, controlled compiler-build, programme and
separate diagnostic gates below pass.

The refreshed, calibrated CPU profile attributes 4.36% of root compiler CPU to
concatenation directly beneath `arm64DeclaredType`, within its 10.03% inclusive
weight. The interface, struct and class searches construct `"." + name` strings
for every candidate in both matching directions. The experiment checks that the
byte preceding an existing suffix is a dot, then uses the existing bytewise
suffix predicate. It changes only those three loops, sharing one small helper.

Lookup order, exact-name lookups, generic-type recognition, nullability and
ownership qualifiers remain unchanged. No cache, public API, object layout,
runtime ABI, floating-point rule or register-allocation policy is introduced.
This is compile-time work removal; identical generated output is a required
measurement gate. No backend output-cache revision is changed for this
semantics-preserving lookup refactor.

## Correctness and test inventory

One temporary programme extracts the actual helper from the candidate source
and compares it with the old predicate. A shared table covers all strings of
length zero through three over `a`, `b`, dot and NUL, plus qualified/nested names,
same-tail lookalikes and UTF-8 names. Two additional assertions cover default-nil
strings. **8,838 cases pass on each of direct ARM64 and LLVM**, using full static
dependencies and the verified main producer. Negative boundaries cannot index
the string because the boolean guard short-circuits. Empty-suffix behaviour
matches the original dot-prefixed predicate.

No permanent test entrypoint or extra suite fixture was added. The property
matrix checks previously untested private matching behaviour in two builds,
rather than compiling each row. Existing namespace and member type-walk families
then pass with the newly self-hosted candidate on both semantic backends. They
retain privacy and moved-receiver diagnostics, class/interface methods, callback
fields, deep string receivers and leak checks. Their different behavioural
coverage justifies keeping both families. Unrelated test families were not
repeated at this correctness checkpoint.

The first temporary diagnostic used an unavailable `hex` function in its failure
message; the message was corrected to report the row number. That setup failure
is retained separately from successful results. An initial relative invocation
also failed to hash its driver after changing directory; the successful run used
the driver's absolute pathname. These are diagnostic setup errors, not compiler
correctness or performance observations.

Three fresh static self-host generations pass, using generic ARM64/neon, one
worker/shard and fresh cache contents at one consistent active pathname. Second
and third generation contents match after normalisation; the third passes the
existing frontend reachability fixture. Source, driver, producer and revision
closing guards pass. Generation times (72, 68 and 67 seconds) are correctness
diagnostics, not a controlled throughput comparison.

The third-generation candidate is 8,904,816 bytes, SHA-256
`5ebeaa596f8dce3a7b432709a2cedc82d6ee10d84a7d754258439f83820acc68`.
The matching suffix predecessor is 8,904,784 bytes; this 32-byte difference is
from compiler source changes under the normal self-host policy. Full-runtime
output size, compilation peak memory and programme output remain separate gates.

## Measurement policy and follow-up

Compare both producers on the same frozen candidate compiler/stdlib input, using
the existing seven-alternating-pair harness with identical-output policy. Use
matching normal self-host runtime policy for the input producers; the unstripped
profiling image is not a substitute baseline. Keep initial fresh dependency-cache
observations separate, record all warm observations, and retain individual
workload controls before deciding promotion. The previous suffix phase's
28.65% saving must not be attributed to this new candidate.

For future amd64, remove temporary qualification strings in its metadata lookup
before adding caches that need lifetime/invalidation rules. This algorithm is
architecture independent, but no amd64 measurement is established here. The
regular bytewise string implementation remains; REV is not part of this change.

The correctness archive retains 41 payload files, including all three compiler
images, matrix input/output, existing-family results, source/producer identities
and reproduction drivers. Independent extraction and every payload hash pass.
Archive SHA-256:
`46593bde79019fd9ba9029b6d9c4a779efd371b89b1d689d6f06e80407cd1fd9`.
Completed caches and local first/second image copies were removed after that
verification; the third-generation producer remains for measurements. Local
archives remain outside Git and are not an off-host backup.

## Seven paired compiler builds

Both matching producers compiled the same frozen candidate compiler and standard
library source, with generic ARM64/neon, balanced optimisation, full static runtime
and standard library, and one worker/shard. Role-specific dependency contents use
the same active pathname. All sixteen normalised outputs match; runtime objects
repeat within roles and match across roles after the existing exact wrapper-name
normalisation. Source/tool/producer/revision/worktree closing guards pass. No
other benchmark, build or profiler ran concurrently.

| Warm pair | Predecessor seconds | Candidate seconds |
| --- | ---: | ---: |
| 1 | 56.98 | 54.99 |
| 2 | 59.26 | 55.08 |
| 3 | 58.05 | 55.83 |
| 4 | 58.08 | 56.45 |
| 5 | 57.54 | 54.71 |
| 6 | 59.48 | 53.30 |
| 7 | 57.12 | 53.24 |

Median paired wall-time change is **-4.918%**, with a 95% paired bootstrap interval
of **-7.054% to -3.492%**. The reused analysis helper's recorded SHA-256 was checked
before reuse; it validates complete cohorts and uses 10,000 resamples with seed
20261019. Separate wall-time medians are 58.05 and 54.99 seconds. All observations,
including the larger sixth-pair difference, remain in the cohort.

Median job peak RSS is **841,580,544 → 841,613,312 bytes** (+32 KiB, about 0.004%).
There is no demonstrated practical peak-memory reduction. This is distinct from
live heap bytes, allocation volume and sampled root/process-tree RSS; none of
those quantities is inferred from the job peak. All sixteen outputs contain
**8,922,144 bytes**. Both producers compile the same new compiler source; its
48-byte difference from the preceding suffix phase's full-runtime output is not
a producer-performance effect.

Initial fresh dependency-cache observations stay separate: **70.52 → 65.94 s**,
with job RSS **890,224,640 → 890,241,024 bytes**. Filesystem caches are retained;
these are not physical-cold observations.

The measurement archive retains 184 payload files, including raw resources,
compiler outputs, producers, runtime-object hashes, source/tool identities and
the reproduction/analysis drivers. Independent extraction and every payload
checksum pass. Archive SHA-256:
`4532f1376f4e6a09e9011e0993ca0aab2c090f6e7c35d4ecc2fd91a9d74a7074`.
Completed dependency caches and duplicate local producers/outputs were removed
after verification; canonical producers and one candidate output remain.

## Programme equivalence and wider correctness

The previous thirteen-fixture preparation was reused only after validating its
fixture and expected-output hashes, prepared-input manifest, all 39 programme
images, original source inventory and the surviving canonical predecessor's
recorded producer identity. The candidate standard library also matches that
recorded source inventory. Removed copied producers were not reported as present:
the canonical predecessor was checked explicitly against the old candidate-role
hash.

Thirteen fresh candidate builds use the original frozen fixture sources, working
directory, standard library, active cache pathname and output pathname, with the
original generic/neon/balanced/full-static settings. **Every candidate programme
is byte-identical to its immediate predecessor image.** The table alongside this
report records each file size. Loaded sections, instructions and encoded frames
therefore remain unchanged. Each candidate and retained LLVM image also passes
its expected output and empty-stderr check (26 executions). Closing programme,
fixture, source, standard-library, producer and revision guards pass.

No new runtime or programme-RSS cohort is claimed for those identical images.
The previous individually recorded baseline/LLVM controls remain their original
cohort; they are not relabelled as fresh candidate measurements. This avoids
repeated timing confirmations of unchanged machine code.

Additional existing controls pass with the third-generation candidate:

- Allocation-unit checks on both backends: CFG/liveness/coalescing, pressure,
  rematerialisation, saved-register/frame reconstruction and conservative limits.
- The complete stack-migration family on both backends: debug, unoptimised and
  aggressive builds, including deep nesting and single-worker cases. Production
  fixtures exercise nested calls and channel/wait suspension.
- Guarded gzip output/history copying: all 14,504 cases in each of native, LLVM
  and native-coroutine configurations, with zero-leak checks.
- Existing mutex/waitgroup cancellation and scoped-owner cancellation fixtures:
  both backends under one and four workers, with small arena slots and exact
  expected stdout/stderr (eight executions).

No permanent test entrypoint or fixture was added. The gzip controller's one-line
`TMPDIR` correction passed the same three existing rows and was committed
independently as `2217959a`. It does not change compiler output or test coverage.
Static dependency flags in a temporary wrapper let the existing stack-migration
controller test the isolated producer without substituting installed libraries.

## Separate phase and process-tree diagnostics

Both producers complete fresh-cache diagnostic builds with phase traces and the
existing process-tree observer, whose control matrix passes. These runs are
separate from ordinary throughput observations. Compiler outputs pass the
frontend fixture and normalised equivalence; source/tool/producer/revision/
worktree closing guards pass. Both files contain 8,922,144 bytes and 8,692,648
loaded-section bytes.

| Diagnostic | Predecessor | Candidate |
| --- | ---: | ---: |
| Wall seconds with observers | 74.03 | 70.47 |
| Job peak RSS bytes | 889798656 | 890257408 |
| Sampled root peak RSS bytes | 832323584 | 840761344 |
| Sampled process-tree peak RSS bytes | 977403904 | 988479488 |
| Reachability seconds | 6.830 | 4.962 |
| Validation seconds | 1.244 | 0.999 |
| Direct emission seconds | 37.076 | 35.098 |
| External assembler seconds | 6.151 | 6.246 |

The observed root and tree maxima rise by 8.44 MB and 11.08 MB in this single
diagnostic pair. Periodic sampling can miss brief peaks, and tree sums can count
shared pages repeatedly; they are not retained-heap measurements. Job peak RSS
rises by 458,752 bytes in the fresh-cache diagnostic, versus 16,384 bytes in the
ordinary initial cache observation and 32,768 bytes between warm medians. No
memory reduction is established, and the single sampled maxima are not treated
as a confirmed material RAM regression. All these observations remain visible.

Live heap bytes and allocation volume remain unavailable: compiler shutdown
bypasses the telemetry report. Those counters were not enabled to manufacture a
partial result. Phase spans and inclusive/exclusive totals are labelled in the
raw summaries; they need not add to wall time. Emission remains the largest
measured phase, with allocation, string search and string construction retained
as future profiling targets.

## Disposition

The measured 4.92% compilation saving justifies the 32 KiB warm peak-RSS cost and
32-byte normal-policy producer increase. Correctness, three-generation
self-hosting, identical generated compiler output, thirteen byte-identical
programmes, lifecycle controls and separate diagnostics pass. The exact one-file
source change is promoted; do not generalise this result into a runtime or peak-RAM
improvement. The scope remains temporary qualification strings in three loops.

The final archive retains 198 payload files covering programme images and reuse
checks, lifecycle controls, raw phase/process records, both diagnostic compiler
images, observer tools and reproduction drivers. Independent extraction and all
payload hashes pass. SHA-256:
`18555ccd11d29f33533f2d20722964ecb3f5c78cc825ef02fb95ca818f912c07`.
Completed caches, copied diagnostic producers and duplicate local compiler images
were removed only after verification. Programme images and canonical producers
remain available, with the full work folder below 3 GB.

The fresh main build uses the exact verified compiler/stdlib source bytes and
passes the frontend reachability fixture and complete strings family (129 checks).
Source/producer/driver/revision closing guards pass. Its optimised unstripped
image remains available for future CPU profiling: **9,684,400 bytes**, SHA-256
`81dcb0aec3e638e9582ecb1e13ad3d92444a5319906ad65f21c6e31dc22dcb90`.
This symbol-retaining image is not a normally stripped size-policy comparison.
The 13-payload promotion archive passed independent extraction and every payload
hash, SHA-256
`82d596e628506093783e24cb2c4c50def5678273910d7fe970904674498cf664`.
Its completed dependency cache was then removed. No installed compiler was
replaced. Identical-source promotion did not repeat three-generation verification
or rebuild the already verified LLVM/programme controls.
