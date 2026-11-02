# Shared ARM64 function instruction information

Validated candidate `f75282b1` reuses decoded instruction information across
local allocation, frame analysis and stack-value forwarding. Seven alternating
warm complete compiler-build pairs show a **6.78% median paired reduction** in
elapsed time. The fourteen compared inputs produce byte-identical assembly and
main objects. Reported compiler-job peak RSS rises by about 0.90 MB; the producer
file grows by 176 bytes. This is a compilation improvement with small measured
resource costs, not a generated-program speed or RAM improvement.

All correctness and source/tool identity gates pass. The measured compilation
savings justify the observed memory and size costs. No generated-program speed
or RAM improvement is attributed to this refactor.

## Change and invariants

One function owns a bounded instruction-information object. Allocation, frame
analysis and forwarding share original lines and decoded fields when their input
overlaps. Exact text keys distinguish changed operands. A frame change creates
fresh effect records while reusing immutable fields; earlier records remain
unchanged. Unknown instructions retain their original text and conservative
effects. Mutable CFG weights and liveness facts stay specific to each occurrence.
The owner is released after each function.

The allocator keeps its existing 64-local and 8,192-operation limits and original
fallbacks. The decode cache holds at most 8,192 unique entries; excess entries use
the existing uncached decoder. The final empty line still counts towards the
operation budget. No instruction selection or output policy changes in this
step, so the backend cache revision remains `arm64-instructions-v2`.

Focused tests cover frame shrink/growth, operand changes, immutable earlier
records, unknown text, frame/forwarding equivalence and cache bounds. Allocation
tests explicitly use a non-nil owner: identical loads outside/inside a loop retain
weights 1/4, repeated CFG construction gets fresh mutable facts, allocation/frame/
saved-register results match the compatibility path, and oversized-function and
65-local inputs retain their original text and frame.

## Provenance and protocol

Darwin ARM64, Apple M1 Max, ten logical CPUs, 32 GiB RAM. Predecessor input is
main `ea20d49e`; candidate source is experimental commit `f75282b1`. Candidate
source was committed after measurement without changing bytes: its committed
diff exactly matches the preserved preparation patch. Both producers use the
same preserved seed, full static runtime/standard library, balanced optimisation,
generic CPU policy and neon machine pipeline.

Seed SHA-256:
`c04124cd23549f7266aaeefea89af98b9a048712d4495fdd849fac7eee27bd58`.
Producer SHA-256 values:

- Predecessor: `d9322f6baa2c64da5e998fded6a68376f9db67172836c8553ac094298cd4a641`.
- Candidate: `05065550ce063c65b36f76b2e50cf0691fcfb3e10f03669f6913983875f99900`.

The existing self-host comparison harness compiles the same frozen main compiler
sources with both producers. Builds run serially, with separate initial per-builder
observations followed by seven alternating warm pairs. Both see the same active
cache and output pathname, retaining separate per-builder dependency-cache
contents. Filesystem caches are not flushed; no affinity is pinned. AC power was
observed before the run, which does not establish invariant power or temperature.
Other activity was limited to brief observation, status recording and read-only
review; no other builds, compiled tests, profiling or benchmarks overlapped.
Phase tracing, allocation counters and LLVM worker-count overrides are unset.
These are full-static comparisons; the macOS default linking policy remains a
separate configuration.

Full source, producer, harness, actual LLVM/Clang/LLD tool identities and cache/
CPU policies are retained and checked. An independent verifier checks all sixteen
raw time/RSS records against the table, observation/image inventories, producer
copies, medians, paired changes and absence of trace/counter reports in ordinary
timing logs.

## Controlled complete-build results

| Measurement | Predecessor | Candidate |
| --- | ---: | ---: |
| Warm median elapsed time | 95.60 s | 89.15 s |
| Warm elapsed range | 95.55–95.74 s | 88.96–89.34 s |
| Warm median timed-job reported maximum RSS | 923,992,064 B | 924,893,184 B |
| Initial elapsed observation, excluded from warm statistics | 106.81 s | 100.21 s |
| Compiled executable bytes, every observation | 11,597,168 B | 11,597,168 B |

Median paired change is **-6.7788%**, with a seeded paired-bootstrap 95% interval
of **-6.8778% to -6.6011%**. RSS medians rise by 901,120 bytes (about 0.098%).
Both initial observations include new dependency-cache contents; neither is a
proved physical cold-cache observation. No observations are removed.

Every generated compiler matches under the existing strict Mach-O UUID/signature
normalisation:
`921c41ecdf12d1694c1035751d9e451e4fdd00b639e85e6566229d29f6343be3`.
Runtime objects repeat within each builder and agree across builders after only
the established wrapper-filename cache-key normalisation. These outputs compile
the frozen main input, so they do not themselves contain the experimental owner.

## Producer size and separate diagnostic profiles

Producer sizes describe the compiler containing the change, independently of the
identical compiler outputs in the timing cohort:

| Producer measurement | Predecessor | Candidate |
| --- | ---: | ---: |
| Executable file | 11,597,168 B | 11,597,344 B |
| Text section | 10,851,576 B | 10,856,504 B |
| Allocated sections, including zero-fill | 11,346,952 B | 11,351,880 B |

The producer file grows by 176 bytes and allocated sections by 4,928 bytes;
padding absorbs most of the section growth in the file-size comparison.

A separate ordered diagnostic pair uses phase tracing and nominal 50 ms process
sampling sleeps plus observer overhead, with fresh per-builder cache contents at
a common active pathname. Existing allocation counters are enabled in both runs,
although their build-command reports are unavailable as explained below. These
instrumented observations are not an additional throughput cohort.

| Diagnostic measurement | Predecessor | Candidate |
| --- | ---: | ---: |
| Sampled compiler-process peak RSS | 902,725,632 B | 902,971,392 B |
| Sampled process-tree peak RSS | 1,087,471,616 B | 1,080,082,432 B |
| Timed-job reported maximum RSS | 971,784,192 B | 972,029,952 B |
| Whole-build elapsed observation | 124.73 s | 117.02 s |
| Direct emission phase | 67.673 s | 59.805 s |
| Reachability phase | 22.687 s | 22.722 s |
| Validation phase | 3.544 s | 3.545 s |
| Assembly phase | 7.557 s | 7.613 s |

The phase observations locate the principal difference in direct emission.
They do not establish a separate phase-speedup percentage. The sampled compiler
peak rises by 245,760 bytes; the small tree difference is not claimed as a memory
saving. `time -l` may report a descendant's maximum, while root samples are
attributed by PID. RSS sums may count shared pages repeatedly; snapshots can miss
brief peaks. None of these values is unique physical RAM or live heap.

Both profiled output compilers have strict normalised content hash
`aba592a4bb6c4d6bf165caa259c12b0e1657aa7d21041f6789b6238c75d2aded`.
Configured paths differ between diagnostic and timing cohorts; no cross-cohort
image identity is asserted.

## Allocation-counter limitation

The first profiling driver stopped after a successful baseline compilation
because it required one allocation-counter report and received none. The build
handler calls `diagnosticExit`, which reaches the exit syscall before the generated
`runtimeTelemetryShutdown` hook. A normal-return `--version` control does emit
one valid counter line, confirming linked/active hooks. Missing build-command
reports are unavailable measurements, not zero allocation activity.

The failed capture script/log and raw baseline data are retained. The resumed
driver finalises that successful baseline and runs only the candidate, preserving
the same enabled-counter flag so instrumentation remains matched. Final output,
source, producer, tool and HEAD checks pass. No exit-policy or runtime ABI change
is made to obtain these optional events. Heap bytes, allocation-byte volume,
aggregate peak stack and build-command allocation-event counts remain unavailable.

## Correctness and workload evidence

Direct/LLVM focused machine and allocation units pass. The same-seed producers
compile all thirteen performance workloads plus the full compiler input into
byte-identical assembly and main objects; expected workload stdout, empty stderr
and zero status are checked. This establishes unchanged frame instructions for
those inputs. It does not measure the producer compiler's aggregate peak stack.

Broad gates pass for allocation ABI/pressure, conservative frame policies,
coroutine-leaf allocation, UBSan, ASan, closure adapters, profiling callbacks,
direct/LLVM shared-library C ABI, coroutine calls/scopes, stack growth,
cancellation and LLVM TSan. All thirteen workloads in three configurations pass
exact stdout, empty stderr and zero status. [Individual workload observations](workload-diagnostics.tsv)
retain executable/text/allocated-section sizes, phase observations and reported
compiler-job RSS. [Direct size checks](workload-size-check.tsv) confirm equal
predecessor/candidate executable and text sizes for every workload. These traced
fresh-cache builds include dependency work; they are not a warm throughput cohort.
Section totals include zero-fill, phase columns are not additive, and their RSS
values are not generated-program RSS. Whole-image identity is not asserted for
these per-workload builds with different configured cache paths.

Both gzip suites pass, including guarded table/range, inflate-copy and streaming
controls. Fresh static self-host builds complete in 101/100/100 seconds using
`-O2 --static-runtime --static-stdlib --cpu=generic`, with fresh cache contents
moved through one consistent active pathname. All three retained binaries have
strict normalised content hash:
`12baf118194f8c507bd7bb60fa275d6653e5d451e03fac447a8392e7621563b7`.
Raw hashes are recorded independently. These gate timings are not throughput
samples. All closing source, producer, actual LLVM/Clang/LLD and helper checks pass.

No new generated-program runtime/RSS cohort is attributed to this compiler-only
refactor. Programme RSS remains distinct from compiler and process-tree RSS;
the existing baseline programme measurements remain available below.

## Remaining costs and references

Direct emission and reachability remain substantial costs in the diagnostic
compiler build. Continue the separately tested local instruction-selection steps,
then use updated per-workload and phase evidence to choose the next bounded
allocator or layout/signature-cache experiment. Existing LLVM optimisation stays
responsible for LLVM optimisation work.

The [original controlled baseline and LLVM comparison](../../../darwin-arm64/performance/results/cpu-decode-confirmation-2026-10-19/README.md),
[Mach-O metadata step](../../../darwin-arm64/performance/results/macho-atoms-2026-10-19/README.md),
[LLVM IR-fragment results](../llvm-ir-fragments-2026-10-19/README.md) and
[separate bounded-LLVM-job experiment](../llvm-job-limit-2026-10-19/README.md)
remain independent evidence. Their percentages are not added into a cumulative
claim with different frozen compiler inputs or protocols.

## Evidence

The evidence archive retains raw observations, individual workload results,
source patches/manifests, producer and tool identities, exact scripts/flags,
CPU/cache/power policy, strict object/image hashes, observer controls, the failed
counter-capture attempt and its normal-return control, and fresh self-host logs.
Generated caches, binaries, object/IR/assembly payloads are omitted and inventoried;
their measured identities remain. Exact reference helper sources accompany the
records. The archive has an internal SHA-256 manifest and is extracted and checked;
the report directory has a separate outer manifest covering the report, tables,
archive, inventory and verification log.

## Fresh macOS default-linking smoke

After retaining the change in main `5e2fb8d1`, the validated third-generation
compiler builds a fresh main-source compiler with full runtime, balanced policy,
generic CPU and no static-runtime/static-stdlib flags. The resulting file is
**11,381,552 bytes** and links `@rpath/libmeh_std.dylib` and
`@rpath/libmeh_runtime.dylib`. Version, source checking and compiling/running the
hello example pass with the matching rebuilt libraries. This is a functional
build check, not another speed comparison or evidence that all direct standard-
library duplication has been removed.

The initial smoke driver incorrectly treated regenerated library outputs as
immutable inputs and staged older copies before the build. Its two library hash
failures and original capture are retained. The corrected capture reuses the
successfully built compiler, captures libraries after build commands, and checks
the matching executable/library set and source/producer identities. No compiler
implementation change was needed. The externally retained additional archive (`default-link-smoke.tar.gz`; see [inventory](../raw-archives.tsv))
contains scripts, logs, dependency lists, sizes and hashes with its own checked
manifest; executable/library binaries and dependency caches are excluded.
