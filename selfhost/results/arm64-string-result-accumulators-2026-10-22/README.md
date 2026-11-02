# Retain multiple-result private string accumulation

The existing private-accumulator classifier only permitted a single direct
return of its string. Extend that rule to permit the accumulator in at most
one direct return operand; all other operands must pass the existing use check.
This includes read-only length inspection. Duplicate references, aliases, field
escapes, defers, typed shadowing and statement-binding fallbacks remain. Parser
return nodes hold operands in `parts`; no return ABI or cleanup code changes.
Both register and indirect paths already retain each result before local cleanup.
The direct backend cache revision changes from 22 to 23; LLVM remains at 2.

Checkpoint `ee35ed0a` on `experiment/arm64-string-result-accumulators`, based on
`385eaea0`, is retained on main after full acceptance. Complete compiler/library/
scripts and affected-test content matches the validated experiment (681 files).
No installed/root compiler is replaced.

Extend the existing accumulator fixture with string/error success and partial
failure, a string in the second result position alongside its length, duplicate
result fallback and a nine-word indirect return. Existing alias/field-escape/
defer cases retain their distinct purpose. Extend the existing IO reader mock
with optional chunk/failure controls and a three-row partial-result table: error
before data, after one short chunk and after multiple chunks. Defaults preserve
all original IO checks. No new runner or overlapping standalone build is added.
Accepted, first-stage candidate and self-rebuilt candidate producers all pass
both fixtures under direct and LLVM, including exact stdout/stderr and zero leaks.

The first candidate teaches the optimisation but its own IO was compiled by the
old seed. Disassembly confirms it still calls `strConcat`. Rebuild it once with
itself before measuring: the resulting producer's `ReadAmount` calls `strAppend`.
Eligible register/indirect fixture bodies append; duplicate-result bodies retain
concatenation. Exact call-site assertions and disassemblies are archived. The
source change is compiler-specific; runtime `strAppend` is unchanged.

| Producer | SHA-256 | Bytes |
| --- | --- | ---: |
| Accepted | `0adf11098a1d3a3cb6d7d3c05d7700872647051178105d7faa5fb8979760eb09` | 9,732,208 |
| Candidate first stage | `3ee6fc7d427908e857877e354f6c7714d43850d228dc90dc77a49e4425b047b6` | 9,732,208 |
| Candidate self-rebuild | `8178c9c4adef274488329a319dc30f70a4a771481d58d0e2649177ad12bb0b43` | 9,732,208 |

Seven alternating warm full-compiler pairs use matching static normal-runtime,
symbol-bearing producers; the fixed workload uses full runtime, balanced,
generic/neon, one worker/shard and role-specific warmed caches activated at one
pathname. Cold observations are separate. Generated output may differ between
roles but must repeat completely within each role under UUID/signature
normalisation. Every image passes frontend validation; each distinct cold image
also compiles and executes the existing coroutine smoke fixture with zero leaks.
Runtime objects repeat within roles and match across roles after normalising only
the exact wrapper filename key. Source/tool/producer guards close.

| Pair | Baseline wall s | Candidate wall s | Saving |
| --- | ---: | ---: | ---: |
| 1 | 32.29 | 31.92 | 1.15% |
| 2 | 32.17 | 31.81 | 1.12% |
| 3 | 32.30 | 32.12 | 0.56% |
| 4 | 30.87 | 31.00 | -0.42% |
| 5 | 30.98 | 30.63 | 1.13% |
| 6 | 30.85 | 30.66 | 0.62% |
| 7 | 30.96 | 30.84 | 0.39% |

Median paired wall saving is 0.616% (range -0.421 to 1.146%). Pair four reverses
slightly; the system-time shift across the run makes role medians misleading:
baseline/candidate wall medians are 30.98/31.00 seconds. User CPU medians are
28.64/28.53 seconds; median paired user saving is about 0.24%. This is not a
compelling compiler-throughput result. Observations 1–3 are preserved as an
unchanged prefix; pairs 4–7 reuse the exact frozen build function and warmed role
caches. The intervening main checkpoint changes only tests/evidence; all measured
compiler/library source bytes remain fixed and closing guards pass.

Median kernel peak RSS is 851,755,008/851,623,936 bytes, effectively unchanged.
Generated full-runtime compiler size is 8,973,984/8,957,472 bytes (16,512 bytes
smaller). Section sizes shrink by 768 bytes; a 16 KiB text-segment alignment step
accounts for most of the file-size difference. Keep this distinct from the normal
static self-host compiler below, whose file size is unchanged.

A separate focused runtime experiment reads a patterned 16 MiB file through
`io.ReadAmount` and verifies every returned byte. Both generated images use the
same flags and source, and disassembly proves concat versus append at the IO
call site. Each passes an initial untimed warm execution with zero leaks. Seven
alternating warm timed pairs preserve exact stdout and input/tool/producer hashes:

| Focused file-read metric | Baseline | Candidate |
| --- | ---: | ---: |
| Median wall seconds | 0.51 | 0.04 |
| Median user seconds | 0.20 | 0.04 |
| Median system seconds | 0.30 | 0.00 |
| Timed-command peak RSS bytes | 35,258,368 | 35,258,368 |
| Executable bytes | 201,360 | 201,360 |

Wall samples span 0.50–0.51 / 0.04–0.05 seconds: approximately 10–13× faster for
this bounded workload. Time is rounded to 0.01 seconds; do not infer finer
precision. These figures include process launch, file reading and byte validation.
Kernel file cache is warm; leak instrumentation runs outside timed observations.
Timed-command memory includes the timeout wrapper and is not an independent
native-root or heap measurement. Separate native-root runs with the freshly
calibrated observer reproduce 35,258,368-byte kernel/periodic peaks and
34,767,184-byte peak physical footprint for both programmes (46/4 samples).
All original input/image identities and full byte-validation output match.
There is no RAM-saving claim. Retain this change for this generated-program
runtime benefit despite the small compiler result; it does not establish a
general programme speedup or a benefit when IO is supplied by an already
optimised shared library. These programmes link both Meh libraries statically.

Existing constructor, emitted allocation/frame, machine-effect/virtual-local,
direct/LLVM stack-migration debug/none/aggressive, guarded gzip and cancellation
checks pass. String lifetime/memory, manual, borrowed and typed-shadow families
pass on both backends, retaining source-labelled rejection diagnostics. The
native accumulator table passes none, DWARF/debug, size, ASan, UBSan, TSan and
A76 modes with exact output and zero leaks. A76 is functional coverage on this
host, not a physical A76 performance claim.

All thirteen fresh candidate images pass semantic controls and equal the
authenticated accepted images completely under UUID/signature/exact-wrapper-key
normalisation. Fresh immediate-predecessor builds reproduce those images too.
`programme-images.tsv` and `predecessor-images.tsv` retain individual results;
`original-programme-runtime.tsv` retains the authenticated original baseline/
direct/LLVM measurements. None of these thirteen workloads regresses or gains
new code; their existing runtime evidence remains applicable. The focused IO
case above exercises the changed lowering independently.

Separate compiler phase/kernel/physical/process-tree runs pass fresh observer
calibration, clocks/sample conservation and closing source/tool/producer guards.
Restore the initial three-pair comparison-only cache snapshot, whose runtime
objects match all seven samples, to exclude the later IO experiment's additional
runtime key. Record that provenance explicitly rather than treating the later
mixed cache as unchanged. Phase observations are diagnostic, not benchmark pairs.

| Separate resource metric | Baseline | Candidate |
| --- | ---: | ---: |
| Builder file bytes | 9,732,208 | 9,732,208 |
| Builder section sizes | 8,734,042 | 8,734,518 |
| Full-runtime output section sizes | 8,744,096 | 8,743,328 |
| Compiler kernel peak RSS bytes | 851,738,624 | 851,623,936 |
| Compiler peak physical footprint bytes | 844,219,304 | 844,153,792 |
| Build/statement entry frames | 7,200 / 2,464 | 7,200 / 2,464 |
| Classifier entry frame bytes | 512 | 544 |

Section sums include zerofill and exclude PAGEZERO/LINKEDIT; they are distinct
from file sizes. Frames are static entry sizes, not maximum stack usage. PS
misses the baseline root peak, and tree sums can count shared pages repeatedly;
`resources.tsv` records those observations separately. Heap bytes/allocation
counts remain unmeasured. Reachability/direct-emission diagnostic times are
2.972/12.745 versus 2.994/12.658 seconds; assembly remains about 6.4 seconds.
The small +476-byte builder section cost and +32-byte classifier frame cost are
accepted for the measured IO runtime benefit. No allocator budgets, float
lowering, output-policy defaults or public/runtime ABI changes are introduced.

The 307-file screen archive was independently verified with bounded sequential
file extraction, size/SHA, hardlinks, full inventory, gzip trailer and closing
original checks. The initial verifier did not interpret PAX long-path metadata;
its failure is preserved, and no cleanup occurred. `verify-screen.rb` reads those
metadata records before checking exact paths. It verified the original unchanged
archive; no samples or builds were rerun. The verifier is recorded here as run
from its original evidence directory. Completed test/build/validation caches and
cold output copies were then retired; warmed role caches were retained through
the extension before the later retirement below.
Restore recorded archive-only paths before replaying historical guards. The
125 MB screen reserve and 3,000,000,000-byte work-folder ceiling stayed in force;
periodic observations reached about 2.99 GB during builds and fell after cleanup.

Future amd64 can reuse the same bounded classification and existing consuming
append runtime contract with its own lowering/return proofs. A separate lead is
appending to provably fresh concatenation temporaries, as LLVM already does;
keep that experiment separate from this rule and from general ownership summaries.

The complete seven-pair/runtime archive passes the same independent sequential
extraction and PAX/link/inventory/size/SHA/trailer/closing checks (412 files).
It includes role caches as they actually existed after the runtime builds,
rather than assuming unchanged incidental metadata. Only then were those role
caches, the duplicate compiler output and the reproducible 16 MiB input retired.
All producers, generated runtime images, source patches and raw observations
remain working. Restore listed archive-only paths before replay. Fresh static
self-host generations complete in 43/43/44 seconds (diagnostic observations)
and reach the normalised stage-two/stage-three fixpoint. Each normal static
compiler is 8,956,672 bytes, unchanged from the accepted predecessor. The retained
third-stage SHA-256 is
`8985e6cfe53e1cd115a2fcba543eb03353cdf996baaf812e51c59b5b117d0c74`.

The 43-file self-host archive passes independent sequential extraction, PAX/link/
inventory/size/SHA/trailer and closing checks. Only the three completed fresh
stage caches and first/second copies were retired; the normal third remains
working. Final acceptance is archived separately (1,065 files) with independent
sequential extraction, PAX/link/inventory/size/SHA/trailer and closing checks.
It includes the actual post-profiling role caches, existing-family logs, all
programme results, observers/calibration, native programme memory and restored
frozen inputs. Only completed caches, the frozen library and duplicate resource
outputs/input were then retired. Restore those paths before historical replay.
Three completed, clean source checkouts were also retired after recording their
retained commits/branches/sparse paths; no untracked or ignored files were
present. All useful producers, normal third generation and raw observations
remain working. Storage remains below 3 GB. No permanent runner was added.
