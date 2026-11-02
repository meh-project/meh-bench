# Compiler self-build measurements

Use these runners to measure complete builds, including assembly and linking.
The [backend guide](../../meh-docs/darwin-arm64-backend.md) describes current behaviour; [verification procedures](../../meh-docs/test-inventory.md) cover correctness,
profiling, resources and future amd64 checks. Individual reports retain exact
inputs and distributions. Historical comparisons use different predecessors and
must not be combined into a cumulative gain.

`MEH_TRACE_PHASES=1` emits `meh-library` spans around runtime and standard-library
analysis, cache validation and generation, including warm calls. Report process
wall time separately; library-wrapper preparation and plan evaluation belong to
the build-controller cost. Static standard-library code is embedded in its
consumer, so its cost cannot be reported as a separate archive build.

## Phase tracing

Compilation phase timing is available without a host profiler. Set
`MEH_TRACE_PHASES` and redirect standard error to retain the machine-readable
phase records; use `--force` or a fresh cache to avoid measuring a cache hit:

```sh
MEH_TRACE_PHASES=1 mehc build mehc/ --force 2>phase.trace
awk -f selfhost/phase-summary.awk phase.trace
```

The summary subtracts nested phases and separates the target from static-runtime
builds. Its phase span covers the recorded timestamps; measure wall time separately
because startup and uninstrumented work can fall outside those records.

The runner's phase and metric records separate analysis, generation, linking
and library work. Tracing is disabled by default. Backend-specific phase names
can change; consult the current records rather than comparing phase counts.

## Correctness gate

`run.sh` verifies three native generations with the existing Mach-O normaliser.
Use fresh stage-cache contents at one consistent active pathname: generated runtime
diagnostics contain that path. A correctness-only full-static run is:

```sh
MEH_SELFHOST_SKIP_TIMING=1 MEH_SELFHOST_STATIC=1 selfhost/run.sh
```

`MEH_SELFHOST_CPU=cortex-a76` applies CPU selection to the three-generation gate;
leave it unset for older seeds. `MEH_SELFHOST_LINKER=mld` selects the in-process
Darwin linker for all three builds; executable names and paths also pass through
as one argument. Leave it unset to preserve the compiler's default linker.
These switches do not change the additional timing
loop, so skip that loop when checking another CPU policy. Require the normalised
second/third fixpoint. Consult the runner for seed/output environment settings.

## Compare complete build costs

Run serially on Darwin/arm64, in a fresh persistent work directory:

```sh
selfhost/compare-codegen.sh /absolute/path/to/mehc .bench-work/new-codegen 7
selfhost/compare-builders.sh /absolute/path/to/baseline /absolute/path/to/candidate .bench-work/new-builders 7 neon
```

| Runner | Holds fixed | Changes |
| --- | --- | --- |
| `compare-codegen.sh` | One authenticated builder and compiler sources | Stack, NEON and LLVM output pipelines, rotating order |
| `compare-builders.sh` | Compiler sources, balanced output policy and active paths | Preserved baseline/candidate builders, alternating pairs |

Both prepare cold caches, then collect seven warm samples per role, checking every
produced compiler outside timings. They record flags, compiler/tool/source/helper
identities, wall/user/system seconds, peak RSS, executable bytes, logs and hashes.
Closing input hashes must match. Warm runs force the programme build while keeping
dependency caches. Do not overlap other builds or benchmarks. Resource accounting
may require elevated execution on macOS.

Builders keep independent dependency-cache contents activated at the same path
outside timings, so compiler identities cannot invalidate each other's warm caches
and runtime diagnostic paths match. The codegen runner prepares each selector at
its actual warm path. Exclude `cold`, `prepare` and `trace` rows from warm medians;
phase traces belong to separate diagnostic runs. One cold pair is an observation,
not a confirmed cold-performance result.

The builder pipeline argument accepts `legacy`, `stack`, `locals` or `neon`
(default). Use `legacy` when bypassing changing machine passes while requiring
unchanged output. The default output policy is `identical`: normalised compiler
images must match across roles. For intentional code-generation differences:

```sh
selfhost/compare-builders.sh /absolute/path/to/baseline /absolute/path/to/candidate .bench-work/new-codegen-costs 7 neon per-builder
```

`per-builder` requires each role's warm images to match its own cold image and
runs the numeric coroutine fixture with a small arena and zero leaks for each
distinct cold compiler. It measures differing emission work as well as compiler
execution; it does not isolate throughput at identical output.

Runtime archive members must repeat byte for byte within each builder. Across
builders only the proved eight-character cache key in the exact NUL-terminated
generated runtime-wrapper filename may be normalised; code and unrelated strings
remain untouched. Member order and raw/normalised hashes are retained separately
from timestamped names. See the [identity investigation](results/runtime-identity-2026-10-19/README.md).
Do not widen normalisation to conceal a failed equality check.

`samples.tsv` retains raw RSS bytes; `summary.tsv` uses KiB for warm median memory.
Keep paired changes and role medians distinct. Retain all samples and report each
workload regression; confirm suspected regressions with 15 alternating pairs.
Unresolved small effects remain experimental. Profile CPU and root/process-tree
memory separately; neither phase weights nor sampled RSS establish heap savings.

## Evidence kept in Git

Commit reproducible test definitions, commands/flags, source/compiler/tool hashes,
individual measurements, concise summaries and decisions. Raw binary archives and
native recordings stay outside Git. [raw-archives.tsv](results/raw-archives.tsv)
records their paths, sizes and SHA-256 hashes; per-report checksums remain valid.

The default local store is `~/.local/share/meh/benchmark-archives`;
`MEH_EVIDENCE_STORE` can select another persistent directory outside the checkout:

```sh
ruby selfhost/evidence-store.rb collect
ruby selfhost/evidence-store.rb restore
ruby selfhost/evidence-store.rb verify
bash selfhost/evidence-store-test.sh
```

`collect` copies and verifies bytes before replacing report copies with ignored
links. Removing already tracked archives from Git is a separate reviewable step.
A fresh clone contains definitions/measurements; raw data requires access to the
store. This store is retention, not an off-host backup; earlier Git commits retain
their original archive objects. The policy covers every `**/results/` tree,
including coroutine/gzip reports, while leaving archive-shaped functional fixtures
outside report trees intact. The shared storage test verifies relocation/repeat
collection, restoration, corruption/traversal rejection and shallow/nested scope.

[export-evidence-definitions.rb](export-evidence-definitions.rb) preserves original
top-level drivers, source fixtures, patches and commands as report `definitions/`.
`source-definitions.tsv` maps archive hash/entry to exported path/size/content hash.
Exports remain verbatim, including original paths. Restore authenticated inputs,
compilers and recorded environment before replaying; do not bulk-execute archival
cleanup controllers or mistake a source snapshot for a newly validated run.

Completed working archives can be relocated losslessly to the mirrored store.
Per-report `working-archives.tsv` records identities and working links preserve
old commands. Retain payload verification receipts. Keep `.bench-work` under 3 GB;
verify independent extraction, inventory, sizes/hashes, links, gzip integrity and
closing originals before retiring owned completed payloads.
