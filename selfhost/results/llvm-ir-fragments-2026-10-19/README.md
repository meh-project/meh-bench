# LLVM identifier rewriting: fewer temporary fragments

The identifier rewriter now retains unchanged text as contiguous spans and
allocates output fragments only at replacements. It preserves the lexer,
identifier mapping, quoting, anonymisation policy and final IR bytes. This
reduces compiler memory and IR-generation time for both ARM64 and AMD64 output;
it does not add transformations already performed by LLVM.

## Measurements

Darwin ARM64 host, Apple M1 Max. Seven alternating warm pairs emitted the full
compiler's Linux/x86_64 LLVM IR, balanced policy, generic CPU, full static
runtime/stdlib, forced emission, tracing disabled. Builds ran serially.

| Measurement | Predecessor | Candidate |
| --- | ---: | ---: |
| Warm median IR-generation wall time | 167.19 s | 163.34 s |
| Warm median emit-job reported RSS maximum | 6,618,349,568 B | 4,311,203,840 B |
| Emitted IR size, every observation | 232,933,913 B | 232,933,913 B |

Median paired wall-time change is -2.19%, with seeded percentile bootstrap
95% interval [-2.45%, -1.69%]. The reported RSS maximum falls 34.9%, about 2.31 GB. The two
initial observations (168.98 / 165.52 s) are recorded separately; no cache flush
establishes these as physical cold-cache measurements. AC power was observed
mid-run, without affinity pinning; this does not prove fixed earlier power policy.

Every measured IR file has SHA-256
`f8c15874bea0e3fd7a7577d49b67cc462f5937281237980ba06f2350f2254f70`.
A separate traced pair reduced identifier rewrite time from 16.599 to 12.892 s.
Its scan and internalisation phases each still take about 11–12 s; total
anonymisation falls from 39.991 to 36.070 s. Traced observations are diagnostic,
outside the ordinary sample cohort.

The seven-pair compilers share an experimental shared-library import change;
their recorded full source manifests differ only in `ir_anonymise.meh`.
That import change is **not promoted here**. Independent standalone builds
exclude it and establish the following full compiler IR identities and costs:

| Target | Predecessor wall / reported RSS maximum | Candidate wall / reported RSS maximum | Identical IR bytes |
| --- | --- | --- | ---: |
| Darwin/arm64 | 165.57 s / 6,551,912,448 B | 161.93 s / 4,268,834,816 B | 230,390,483 |
| Linux/x86_64 | 167.95 s / 6,618,382,336 B | 164.63 s / 4,311,236,608 B | 232,933,913 |

These standalone observations enabled phase tracing and are not an additional
throughput sample set. RSS maxima here come from `time -l`, whose timed-job
statistic can reflect a descendant rather than only the compiler. These emit-only
runs do not execute `opt` or `llc`; sampled compiler and process-tree observations
are reported separately in the full-build memory report. Raw measurements and
the reported reduction are unchanged. Darwin IR SHA-256 is
`5f827f9acca5afe1c4170c99bdbc80745b1469ed8f6305f96de8c48c4f4a3c41`;
Linux IR matches the seven-pair cohort. LLVM verification passed on both.

## Correctness and limitations

Focused production-helper tests pass through direct and LLVM backends, covering
identifier boundaries, quoted/escaped identifiers, quoted constants, metadata,
trailing unmapped tokens and incomplete input. Fresh full static self-host
builds took 110 / 108 / 109 s; generations two and three have identical content
under the repository's Mach-O UUID/signature normalisation. Raw executable
hashes differ and are retained alongside the normalised content hashes.
Closure adapters, profile callbacks, direct record-library ABI and shared C ABI
controls with both provider backends passed.

Two inherited failures remain explicit. The original anonymisation test rejects
stable `@mehfn` names in both compilers; all four captured IR files are identical.
The structural test passes its native, module-coroutine and Linux checks, then
fails WASM emission with unresolved `meh_current_fp` in both compilers, with
identical diagnostics. Neither test was weakened. Neither entire script is
green. The native string-append assertion after the WASM block was run
separately and passed, including LLVM verification. WASM is deferred at the
user's request; no WASM repair or acceptance is part of this step.

All 13 workloads pass in candidate LLVM, candidate direct and predecessor
direct configurations (39 builds/executions). Every direct executable size
and text-section size matches its predecessor; individual results are in
`direct-size-comparison.tsv`. These are semantic/size controls, not new
repeated programme-runtime measurements.

Gzip differential controls pass with both direct and LLVM selection, including
codec regressions, stream tables, guarded match/copy checks and independent
system-gzip decoding. Source, fixture, executable and compiler identities
were verified again after the controls completed.

The workload harness deliberately uses separate per-configuration cache paths.
Direct binaries embed those paths in a runtime diagnostic string, so equal
binary sizes are not a claim of byte identity. The observed hot-loop pair
has a three-byte string-section difference from `baseline-direct` versus
`darwin-arm64`, with an address adjustment in code and a different Mach-O UUID.
Individual executable/text/string sizes and original hashes are retained;
output was not normalised to manufacture identity.

The output transformation is byte-preserving, so no backend cache revision
changes. Both standalone compiler executables are 11,597,168 bytes. No runtime,
ABI, floating-point lowering, CPU default or optimisation policy changes are
included. RSS is not a heap measurement. These emit-only
measurements launch neither `opt` nor LLVM code-generation workers, so the
2.31 GB saving is not the accumulated memory of ten workers. Full LLVM build
wall time and process-tree memory remain separate measurements; generated
programme RSS is not inferred from compiler RSS.

## Evidence

The external measurement archive (`measurement-evidence.tar.gz`; see [inventory](../raw-archives.tsv)) retains raw samples,
resource reports, source/compiler
and tool hashes, flags/cache policy, separate traced runs and the earlier
rejected early-output-release trial. The
external validation archive (`validation-evidence.tar.gz`; see [inventory](../raw-archives.tsv)) retains standalone
source/test snapshots, guards, IR hashes, self-host logs and individual workload
results. Large generated IR, binaries and caches remain outside the archives.

The standalone predecessor/candidate were built from the same metadata-v2 seed
and frozen `a5a8267a` compiler sources plus this patch. A later documentation-only
commit `a3a54237` records the future architecture module; source guards remained
unchanged. The plan-only `a017cadc` commit followed the serial controls. Exact
compiler and source identities are archived, rather than inferred from version
strings.

Archive inventories and extraction verification logs are included beside the
archives. Each archive contains its own `SHA256SUMS`; the outer manifest covers
the published report and artifacts. The unchanged original comparison remains
in the [controlled baseline](../../../../bench/darwin-arm64/performance/results/cpu-decode-confirmation-2026-10-19/README.md).
