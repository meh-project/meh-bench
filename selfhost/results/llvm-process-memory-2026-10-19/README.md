# Full LLVM build memory after identifier-fragment reduction

The identifier-fragment change reduces memory retained by the compiler across
LLVM optimisation and code generation. It does not remove the memory used by
parallel LLVM workers. The [seven-pair emit-IR results](../llvm-ir-fragments-2026-10-19/README.md)
remain the controlled throughput comparison; this report adds separate diagnostic
full-build process-tree observations.

## Configuration and provenance

Darwin ARM64, Apple M1 Max, 32 GiB RAM, ten logical CPUs. Both verified builders
from the identifier-fragment step compile the same frozen `49fa3e46` compiler
sources, generic CPU, balanced policy, full static runtime and standard library.
`MEH_LLVM_SHARDS=10` explicitly selects ten partitions. Builds run serially,
with phase tracing, new configured caches and nominal 50 ms RSS observation
intervals (actual samples include observer overhead). Filesystem caches are not
flushed and CPU affinity is not pinned. An isolated source worktree was prepared
during the first run; no other compiler builds/tests/benchmarks ran concurrently.
These ordered diagnostic runs cannot establish a whole-build speedup.

The observer records only the compiler's process subtree, retaining raw PID,
parent, command and RSS records. Its synthetic controls check nesting, component
counts, unrelated-process exclusion and a missing root. macOS sometimes prints
`(llc)` instead of a path; the original observer counts this as another child.
Post-processing explicitly recognises `(llc)` and `(opt)`, retaining all original
records and verifying that compiler RSS, total RSS and child counts do not change.
A separate fixture covers path, short-name, parenthesised-name and defunct forms.

## Ten-worker results

| Measurement | Predecessor | Candidate |
| --- | ---: | ---: |
| Timed-job reported maximum RSS (`time -l`) | 6,550,634,496 B | 4,269,195,264 B |
| Sampled compiler peak RSS | 6,321,586,176 B | 4,038,803,456 B |
| Sampled process-tree peak RSS | 11,229,495,296 B | 9,336,471,552 B |
| Compiler RSS at process-tree peak | 5,193,416,704 B | 3,223,388,160 B |
| Code-generation children at that peak | 6,036,078,592 B | 6,113,083,392 B |
| Maximum observed `llc` count | 10 | 10 |
| Executable size | 25,266,960 B | 25,266,960 B |

Sampled process-tree peak falls **16.9%**, about 1.89 GB. The compiler retains
about 1.97 GB less at those peaks; code-generation child memory remains roughly
6.0–6.1 GB. Thus the earlier 34.9% emit-only RSS reduction must not be presented
as a 35% reduction in the entire build, or as savings in ten LLVM workers.
The `time -l` value is a reported maximum for the timed job and may come from a
descendant; it is not a proved compiler-only kernel peak. Sampled compiler RSS
is attributed directly by PID, but snapshots can miss short spikes. Neither
measurement is a live-heap measurement. A separate parent/child control confirms
this attribution distinction; see the [control and archived raw samples](../llvm-job-limit-2026-10-19/README.md#rss-attribution-control).
The raw values and sampled tree totals are unchanged.

At each tree peak nine `llc` processes retain memory and another child is
reported defunct with zero RSS. The ten workers are all observed earlier.
Independent component maxima occur at different times and must not be added.
Peak single-worker RSS is about 0.90 GB; optimiser peak RSS is 3.56 / 3.27 GB
in these observations. No optimiser/worker memory improvement is attributed
to this compiler change.

The candidate's largest original other-child sample is ten concurrent
`llvm-extract` processes totalling 3.13 GB during partitioning. That peak is
separate from code generation; it is not additional memory to add to the
already measured tree peak.

Both full builds pass their compiler output smoke check and source/tool guards.
Their executables have identical content after the repository's strict Mach-O
UUID/signature normalisation:
`f3194ec795a7d5129090a2743e20c27bcb4528c8f884253979c3a9acdfe5555a`.
Raw hashes are retained separately. Generated IR metrics agree at 230,379,115
bytes, 5,766,136 lines and 6,297 functions; IR metrics alone are not a byte hash.

Diagnostic wall times are 362.71 / 331.83 s. Phase observations are:

| Phase | Predecessor | Candidate |
| --- | ---: | ---: |
| IR generation including anonymisation | 167.853 s | 161.578 s |
| LLVM optimisation and partitioning | 161.198 s | 141.342 s |
| LLVM code generation | 17.290 s | 13.732 s |

The sizeable variation in unchanged LLVM work reinforces the need for alternating
pairs before making whole-build latency claims. These phase costs identify where
further work belongs, without justifying a new LLVM optimisation pass or a default
concurrency change.

## Four-worker follow-up

The four-partition candidate run passes its output smoke check and source/tool
guards. Its sampled process-tree peak is **9,250,275,328 B**, only 0.9% below
the ten-partition candidate. At that peak the compiler uses 3,223,207,936 B
and four `llc` processes use 6,027,067,392 B. Peak single-worker RSS rises to
1,769,668,608 B: fewer, larger partitions retain roughly the same total worker
memory. This is not evidence of a useful memory reduction from partition count
alone.

Diagnostic wall time is 364.80 s: IR generation 165.047 s, LLVM
optimisation/partitioning 158.373 s and code generation 25.322 s. These single
ordered observations do not establish a latency regression percentage. The
four-partition executable is 25,266,816 B; partitioning can change code layout,
so no cross-partition byte-identity claim is made.

The current default follows online CPU count, capped at ten; explicit
`MEH_LLVM_SHARDS` or `MEHPROCS` can override it. A four-core host would normally
select four partitions. A four-worker observation on this M1 host is not a
physical Cortex-A76/Pi benchmark. Candidate sampled RSS sums are 8.70 GiB at
ten partitions and 8.62 GiB at four, so neither establishes an 8 GiB host fit.
RSS sums can count shared pages repeatedly, and sampled peaks can miss brief
spikes; actual unique physical RAM, heap volume and Pi hardware behaviour remain
unmeasured. Manual Pi testing remains separate from release acceptance.

## Remaining costs and next bounded work

LLVM IR preparation and LLVM optimisation dominate wall time; code generation
is a smaller latency component with a large concurrent-memory cost. Keep worker
count experiments separate from compiler changes and retain explicit settings.
Review private-definition linkage as a separate correctness-sensitive experiment
so LLVM's existing dead-code elimination can do its job; do not duplicate it in
a frontend optimiser or change runtime/library exports to obtain a size result.

The next bounded memory experiment should decouple partition count from maximum
concurrent LLVM jobs: retain ten small partitions but run only a bounded number
at once. Require identical output and explicit policy, meaningful process/error
tests and a measured memory/latency trade-off before recommending it. Simply
reducing partition count does not provide that result here.

The prepared direct-backend experiment shares function instruction information
across allocation, frame analysis and stack-value forwarding. It must first
demonstrate exact assembly/object equivalence, then justify its cache/memory/size
costs with paired compilation measurements and semantic/self-host gates.
No compiler change or architecture-module integration is promoted by this report.

## Evidence

The externally retained evidence archive (`evidence.tar.gz`; see [inventory](../raw-archives.tsv)) includes original raw process/resource
records, phase logs, source/compiler/tool identities, observer controls,
post-processing scripts and fixtures, output hashes and policy. It excludes
binaries, generated IR and caches. The archive has its own `SHA256SUMS`; an
outer manifest covers this report, summary tables, archive inventory and
extraction verification log. All reported measurements remain distinguishable
from the controlled seven-pair emit-only cohort.
