# Meh benchmarks

This standalone repository contains benchmark sources, fixtures, runners and
historical measurements extracted from compiler commit
`25c1ae2952ae3df9a073aea83cf4e5336b969311`. It starts from that snapshot;
compiler Git history has not been rewritten. Historical results and captured
experiment commands are preserved as evidence, including their original paths.

Place this checkout at `../meh-bench` beside the compiler checkout `../meh`.
Active shell runners find fixtures through `MEH_BENCH_ROOT` (default: this
checkout) and compiler sources through `MEH_COMPILER_ROOT` (default: `../meh`).
Compiler-side regressions default to the compiler's sibling `../meh-bench`.
Set both variables to absolute paths for other layouts, including paths with
spaces. Runners can be invoked from another working directory. Benchmark
commands written in Meh also honour `MEH_BENCH_ROOT`, defaulting to
`../meh-bench` relative to the working directory.

Compilers default to `mehc` on PATH; existing `MEH`, `MEHC` and baseline overrides
remain available. Historical C++ compiler/runtime dependencies use
`MEH_BOOTSTRAP_ROOT`, defaulting to the compiler's sibling `../meh-bootstrap`.
Shared build, LLVM discovery and self-hosting helpers remain in the compiler
checkout. No compiler installation or readiness is implied by these benchmarks.

Run helper regressions with `bash tests/selfhost_phase_summary_test.sh`,
`bash tests/performance_medians_test.sh`,
`bash tests/performance_fixture_selection_test.sh`,
`bash tests/coro_lock_summary_test.sh` and `bash selfhost/evidence-store-test.sh`.
`bash tests/paths_test.sh` checks checkout discovery and diagnostics. The fixture-selection regression requires Darwin/arm64 and compiler helpers.
Use `darwin-arm64/run.sh --list` or `acceptance/run-direct.sh --list` to select
bounded checks. Measurements retain their existing flags and sample counts.

Raw archives remain in the external evidence store. `selfhost/evidence-store.rb`
accepts `collect`, `restore` and `verify`, with `MEH_EVIDENCE_STORE` overriding the
store directory. Historic inventory keys and store paths retain `bench/`; local
paths are flattened. Never edit historical measurements to update old commands.

## Release tagging

Benchmark release tags must be annotated and exactly match the corresponding
latest safe compiler release version. Do not create or advance a benchmark tag
until the user confirms that compiler version is safe and authorises release
tagging. Do not infer readiness from a compiler tag or invent an independent
benchmark version. This extraction is deliberately untagged.

The main repository contains internal compiler and runtime checks. The gzip
comparison harness also measures the Meh implementation against C++ zlib and
Go; it lives in `gzip/compare` and expects mehc, go and c++ on PATH.
Pinned Canterbury, Aozora Japanese poetry and ORACC Akkadian cuneiform inputs
and a per-file comparison runner live in [gzip/corpus](gzip/corpus/README.md).

## Darwin/arm64 checks

`darwin-arm64/run.sh` runs the in-tree Darwin/arm64 acceptance driver on
a Darwin/arm64 host. Many checks compare the direct and LLVM backends; the
driver does not yet provide a full direct-only mode. Pass one or more named
checks to run only those checks; `--list` prints named top-level checks and
standalone helper checks in their full-run order. For example:

```sh
darwin-arm64/run.sh --list
darwin-arm64/run.sh check_interface_multi_results
```

The driver skips performance measurements by default. Set
`MEH_RUN_BENCHMARKS=1` to opt in. To resume a full run after interruption,
set `MEH_CHECKPOINT_FILE` to a writable file path. Completed top-level checks
are skipped on a subsequent run when the compiler, relevant sources, host and
run configuration still match. The file is reset automatically when that
fingerprint changes. Checkpoints apply to named `check_*` calls, including
top-level helper-script wrappers; nested helpers still rerun as part of their
parent check. A selected check always runs from the beginning so its temporary
intermediate files are recreated.

To prepare a manual checkpoint, run `--list` once with
`MEH_CHECKPOINT_FILE` set, then add `skip:check_name` lines after the generated
`fingerprint:` line for earlier named checks. Standalone helper checks now have
`check_driver_*` names and can be skipped or selected in the same way.
The listed check names are unique. Per-check platform, architecture and
backend metadata remain to be added.

| directory | what it measures | how to run |
|-----------|------------------|------------|
| assembly/ | native code size, optimisation, encoding and throughput | [asm-bench](assembly/README.md) |
| compiler/ | compiler clean build and cache fast path | compiler/run.sh |
| selfhost/ | mehc fixpoint and self-build timing | selfhost/run.sh |
| darwin-arm64/performance/ | matched LLVM/direct hot loops, floats, string scans and interface dispatch | see its README.md |
| size/ | base binary overhead | size/run.sh |
| features/ | language feature coverage | features/run.sh |
| strings/ | internal string stdlib hotspots | strings/run.sh |
| gzip/ | deterministic compression and decompression workload | gzip/run.sh |
| sort/ | comparison of in-place sorting algorithms on identical inputs | sort/run.sh |
| parse/ | C++ and Meh parser AST parity | parse/run.sh |
| check/ | C++ and Meh type-check parity | check/run.sh |
| bridge/ | stage-1/stage-2 build output parity | bridge/run.sh |
| ir/ | Meh-generated LLVM IR output parity | ir/run.sh |
| coro/ | coroutine and scheduler speed/memory comparison | coro/run.sh |
| mehk/ | cold interpreted/native mehk graph generation | mehk/run.sh |

## Parse parity

parse/ parses the corpus with both front ends and compares canonical AST
dumps byte for byte. Files both sides reject pass; accepted files must match.

## Check parity

check/ compares accept/reject results from the C++ compiler and the
Meh-written analyser. Known differences are tracked in check/known.tsv.

## Compiler-stage parity

bridge/ builds deterministic programs with the C++ stage-1 compiler and the
self-hosted stage-2 compiler, then compares their output and exit status.
Programs requiring features not present in stage 1 remain explicitly listed
as skipped cases.

## Meh-generated IR

ir/ lowers supported programs through mehc-generated LLVM IR, links them
against the runtime and compares their output with direct C++-driver builds.

## Self-hosting

selfhost/ builds mehc through successive compiler stages and checks the
content-identical fixpoint (only Mach-O UUID and signing metadata are
normalised). Use `./selfhost/run.sh` for the full
reproducibility gate and cold/warm self-build phase breakdown. The timing report
separates dependency preparation, analysis, backend emission, assembly and
linking so the direct backend can be profiled independently of LLVM.

## Mehk graph generation

`mehk/run.sh` measures a cold graph-only controller run through the stage-2
interpreter. Each sample has a separate cache, and the benchmark is
observational rather than a test gate:

```sh
REPEATS=5 ./mehk/run.sh
```

## Gzip profiling

`gzip/run.sh` builds a deterministic native workload and measures
compression and decompression separately. It reports the workload size,
compressed size, best elapsed time, throughput and peak resident memory:

```sh
./gzip/run.sh
REPEATS=5 MEH_GZIP_SIZE=16777216 ./gzip/run.sh
```

For CPU attribution, build the same workload and run one operation under the
host profiler. The timed operation is repeated with `MEH_GZIP_ITERS` and the
corpus is created before timing starts:

```sh
mehc build gzip/profile.meh -o /tmp/meh-gzip-profile --force
MEH_GZIP_MODE=compress MEH_GZIP_ITERS=3 /tmp/meh-gzip-profile & pid=$!
sample "$pid" 10 -file /tmp/meh-gzip-compress.sample.txt
wait "$pid"
MEH_GZIP_MODE=decompress MEH_GZIP_ITERS=3 /tmp/meh-gzip-profile & pid=$!
sample "$pid" 10 -file /tmp/meh-gzip-decompress.sample.txt
wait "$pid"
MEH_GZIP_MODE=compress MEH_GZIP_ITERS=3 perf record --call-graph dwarf /tmp/meh-gzip-profile
perf report
```

The runtime also has an opt-in bounded sampler. Build with
`--profile-symbols` to retain symbols at normal optimisation levels, set
`MEH_PROFILE_OUTPUT` when running the workload, then aggregate its stacks with
`scripts/profile-report.sh profile.out /tmp/meh-gzip-profile`.

The `sample` commands apply to macOS and the `perf` commands to Linux; an
external profiler is optional and is not required for the benchmark checks.

## Sort comparison

`sort/run.sh` measures the median sorting time for the default stable
sort, comparator-based algorithms, and the integer radix/counting sorts. Each
method receives the same deterministic input; copying and validation are
outside the timed interval. Insertion sort is included only for inputs of at
most 4,096 elements.

```sh
sort/run.sh
REPEATS=5 MEH_SORT_SIZE=50000 MEH_SORT_PATTERN=runs sort/run.sh
```

For the third-party comparison, run the shell harness from the project root:

```sh
gzip/compare/run.sh
```

Measured Darwin/arm64 results and codec changes are recorded in
[gzip/efficiency.md](gzip/efficiency.md).

Its decompression rows deliberately measure different things:

- `inflate-memory` preloads the compressed bytes, times only inflation, and
  writes decoded bytes after timing for byte-for-byte verification.
- `gunzip-stream` opens the source before timing, then times source reads,
  streaming gzip decoding and copying to a discard writer. It excludes source
  open and close activity and all destination-file I/O. Streaming gzip uses a
  seeded native IEEE CRC-32 update when supported by the target, with the
  portable fallback retained for other targets.

## Extraction verification

The extraction verified all 6,713 original files and symlinks before removal,
including permissions, 5,523 byte-identical historical files and 140 unchanged
archive symlink targets. Summary, median, fixture-selection, wrapper, evidence
store and checkout-path regressions passed. Temporary evidence stores exercised
restoration, corruption rejection and traversal rejection. Space-containing
paths, sibling defaults, explicit overrides, foreign working directories,
runner listing and acceptance selection passed.

Bounded `hot_loop` preparation passed for native and LLVM backends. Compiler
C extern tuple-record and interface-tuple coroutine regressions passed using
relocated fixtures, including address sanitisation and zero-leak assertions.
The installed compiler reported `v0.74.0-dirty`; these checks do not certify a
compiler release or replace performance baselines.

The existing `features/bench.meh` check fails because `RunMeasured` lacks its
`os.` qualifier; the original compiler-repository copy fails identically.
Other changed Meh sources type-check. Historical patches retain their original
whitespace, which triggers Git whitespace checks on the initial snapshot.
