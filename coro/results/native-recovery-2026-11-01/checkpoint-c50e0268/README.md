# Native coroutine performance checkpoint

**Recovery is incomplete.** This checkpoint restores dense-stack memory use and
substantially reduces native latency, but several rows remain slower than the
accepted comparable results and fresh LLVM controls. It is not an accepted
replacement or a claim of full recovery.

Compiler checkpoint: `c50e026896d9d6465821dc64e5ddfe84bba5c9bb`.
The preserved compiler was built from `221d501d`; every benchmark variant uses
identical checkpoint standard-library and workload sources. Thus the preserved
compiler comparison isolates compiler generation, rather than replaying an old
runtime against changed workloads. The October boundary was `1eb2be98`, which
changed Darwin ARM64 runtime image generation to the native backend.

The repaired compiler separates scalar stack-home reuse from preserved-register
allocation, packs proven scalar homes around pinned storage, rematerialises
literal scalar values and uses caller registers only for homes dead at calls
and opaque transitions. Encoded cancellation roots and exposed addresses keep
frames pinned. Named literal raw-memory offsets, disabled hooks, scalar helper
calls, redundant copies and stack-guard instruction costs also receive focused
improvements. Execution records use the existing bulk-clearing helper.

## Measurement

Apple M1 Max, 10 cores, 32 GiB; Darwin 25.6.0 arm64. Balanced optimisation,
embedded providers, default arenas, dynamic workers at 1, 2, 4 and 10, unchanged
ordinary workload sizes. Each cell has eleven alternating baseline/native/LLVM
samples: 1,056 observations in total. LLVM controls are freshly compiled from
the same sources; their runtime is incorporated into LLVM IR, rather than a
separate archive. No larger arenas, disabled stack checks or LLVM fallback are
used by the native candidate.

All 24 programmes were built before clean measurement. An earlier controller
started timing while validation builds were active; its partial samples remain
in the retained build directory as diagnostics. The clean run rechecked all
source, binary and provider hashes, reused those exact binaries, and repeated
all samples after validation compilation finished. Closing hashes also match.
The clean interval was 22:26:12–22:32:07 UTC on 1 November 2026.

Single-worker medians follow. Full median, p95 and maximum peak RSS for every
worker setting are in [summary.tsv](summary.tsv); every clean observation is in
[samples.tsv](samples.tsv). All times below are milliseconds.

| Workload | Preserved native (ms) | Candidate (ms) | LLVM (ms) | Candidate / LLVM |
| --- | ---: | ---: | ---: | ---: |
| `spawnwarm` | 1136.110 | 104.831 | 70.487 | 1.487 |
| `fanout` | 745.539 | 40.487 | 18.893 | 2.143 |
| `mass` | 1117.291 | 80.369 | 59.073 | 1.361 |
| `pingpong` | 499.604 | 356.459 | 185.473 | 1.922 |
| `select` | 137.400 | 104.070 | 91.701 | 1.135 |
| `depth` | 0.323 | 0.291 | 0.276 | 1.054 |
| `spawnburst` | 1517.493 | 83.121 | 43.596 | 1.907 |
| `spawnlocal` | 1098.431 | 83.412 | 55.430 | 1.505 |

At ten workers, spawnwarm is 124.006 ms versus LLVM's 135.798 ms; fanout is
103.850 ms versus 100.751 ms. Single-worker mass peak RSS is 221,790,208 bytes
versus LLVM's 221,691,904 bytes. Spawnlocal peak RSS is 222,593,024 bytes versus
LLVM's 228,900,864 bytes. The preserved native mass result uses 1,699,266,560 bytes.

The [18 October registered results](../../runtime-rebaseline-2026-10-18/README.md)
accepted fanout at 20.878 ms with one worker and 102.330 ms with ten. The current
single-worker 40.487 ms still fails recovery; its fresh LLVM control is 18.893 ms.
Changes since historical measurements prevent treating every old workload row
as directly comparable. Fresh controls remain necessary.

## Verification

- Three fresh static compiler generations: 86, 88 and 88 seconds. The existing
  UUID/signature normalisation gives identical second/third contents, recorded
  in [selfhost-normalised.sha256](selfhost-normalised.sha256).
- The current native machine producer, independent assembler/LLVM controls, condition
  and Boolean execution checks, allocation/liveness cases, raw volatile access,
  scalar helper expansion, protected modes and coroutine execution pass. The
  call-free allocation and guard changes also pass an LLVM-built machine-unit
  producer.
- Cancellation pressure passes on native and LLVM, with ordinary, address and
  thread sanitizer builds at one and four workers. Migration passes with debug,
  none and aggressive policies. The complete arena stress controller passes.
- Exact context relocation checks pass for Darwin/Linux ARM64/x86_64 helper
  sequences. Runtime pipeline, partial-cache recovery, cache directory and
  concurrent native runtime cache suites pass.
- An isolated installation contains the checkpoint compiler and matching native
  shared runtime/standard libraries. Installed Meh sources match the frozen
  source hashes. A shared spawnlocal programme completes 10,000 tasks; dyld
  diagnostics confirm both libraries load from that isolated prefix.
- State transitions, scope-owner cancellation, close broadcast, unbuffered
  direct select, detached scope ordering and frame-root homes pass against the
  isolated compiler. Commit `7e98c87b` makes discarded receives unambiguous in
  three existing fixtures; the old forms fail analysis identically with the
  preserved and candidate compilers. Run-controller checks use a private working
  directory with `build/run` prepared. These checks do not certify automatic
  creation of that CLI output directory.

The user's installation is unchanged. The broad byte-at-a-time comparison,
clearing and copying audit remains last in `TODO.md`, after coroutine recovery.

## Reproduction and retained evidence

[provenance.txt](provenance.txt), [sources.sha256](sources.sha256),
[binaries.sha256](binaries.sha256), [providers.sha256](providers.sha256) and
[compilers-and-shared.sha256](compilers-and-shared.sha256) identify the inputs
and outputs. Provider and binary paths are relative to the retained build
results; compiler/shared-library records use logical names.

[commands.sh](commands.sh) preserves the build arguments with two directory
aliases: `EVIDENCE` is `.bench-work/coro-native-recovery` and `FROZEN_SOURCE` is
its `checkpoint-source` detached checkout. The actual timing controller is
[measure.sh](measure.sh), whose measurement section is copied unchanged from
`bench/coro/backends.sh` at the checkpoint. Invoke it with the retained build
results, frozen source directory and a fresh output directory. It authenticates
inputs and verifies closing hashes as well as recording stdout/stderr per run.

Complete build logs, initial and clean raw programme outputs, interrupted
samples, validation logs, profiles, binaries and provider archives remain under
`.bench-work/coro-native-recovery/`. The original builds are in
`checkpoint-matrix/`, clean timing in `checkpoint-clean-samples/`, self-host
proof in `checkpoint-fixpoint/` and the installation in `checkpoint-prefix/`.
Binaries and archives are deliberately excluded from Git.
