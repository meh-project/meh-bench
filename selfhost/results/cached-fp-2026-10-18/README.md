# Compiler build costs after cached FP code generation

Seven interleaved warm pairs compare two preserved native compiler binaries on
identical compiler/stdlib input at `979b9702`, balanced optimisation and the
NEON selector. The baseline is the preserved-register-forwarding builder; the
candidate is the refreshed native fixpoint compiler after the cached-FP phase.
`per-builder/builders.sha256` pins both binaries. This measures full build costs
across changing machine passes, including their different emission work. It
is not an identical-output isolation of builder execution speed or attribution
to one optimisation.

Apple M1 Max, Darwin 25.6 arm64 / macOS 26.7.1, LLVM 23.1.3. Both builders report
`v0.73.2-dirty`. Commands build the same `mehc` with
`-Obalanced --runtime full --static-runtime --static-stdlib --force`.

| Warm metric | Baseline | Candidate |
| --- | ---: | ---: |
| Median wall time (s) | 108.07 | 108.49 |
| Wall range (s) | 106.31–109.72 | 106.86–113.14 |
| Nearest-rank p95 wall time (s) | 109.72 | 113.14 |
| Median user CPU (s) | 102.16 | 102.56 |
| Median system CPU (s) | 5.83 | 5.91 |
| Median peak RSS (KiB) | 898,096 | 898,128 |
| Peak RSS range (KiB) | 898,080–898,112 | 898,112–898,128 |
| Median executable size (bytes) | 11,633,072 | 11,633,072 |

Median wall time is about 0.4% higher (0.42 s); distributions overlap. Peak RSS
is 32 KiB higher, visible without rounding to MiB. No median regression above
5% appears here. Seven samples provide a limited tail estimate: p95 is the
largest observation. These build-cost results are separate from the
[FP runtime improvements](../../../coro/results/cached-fp-integration-2026-10-18/README.md).
The earlier [one-builder pipeline comparison](../codegen-2026-10-18/README.md)
uses different recorded inputs and cannot isolate this phase's execution cost.

## Output identity and validation

The first strict-mode attempt correctly rejected cross-builder equality. Both
outputs checked the reachability fixture successfully, but the candidate's
machine-code section was 64 bytes smaller. The source and builder hashes were
unchanged, and all runtime object bytes matched. `strict-stop/` preserves both
cold resource observations, checks, identities, section listings and the
original runner from its recorded Git revision. These single cold observations
are excluded from warm statistics; the stopped attempt is not a completed
comparison and is not combined with the next cohort.

The completed cohort explicitly selects `per-builder` output policy. Every
warm compiler image matches its own cold image under the existing Mach-O
UUID/signature normaliser. All runtime object bytes match across all sixteen
observations, including both builders. Each distinct cold compiler also builds
and executes the numeric coroutine fixture with a compact arena and zero leaks,
outside timings. Every output compiler checks the reachability fixture.
Before/after source manifests match; builder and runner/normaliser/summary
helper hashes also match. All **sixteen builds and checks**, including the two
cold preparations, complete successfully. No sample is omitted.

Each builder retains its dependency cache, activated at one shared physical
path outside measured commands. This prevents runtime diagnostic source-path
strings from differing between subjects. Validation uses separate caches and
is outside the timed command. Builds/profiles/timings from this workflow do not
overlap the collection. The coroutine rebaseline waits for the exact benchmark
process and validates completion before starting.

## Evidence

`per-builder/samples.tsv` retains all raw observations; `summary.tsv` independently
re-derives warm medians, ranges, nearest-rank p95 and KiB memory from the raw
resource logs and cross-checks the original medians. The original generic
`medians.tsv` retains RSS bytes. Source, builder and tool manifests, normalised
hashes, build/check/smoke logs, raw resources and host/flag metadata accompany it.
`runner.sh` is the exact measured script at a different directory depth;
`measured-runner.patch` records its changes from `979b9702`. The working runner
also produces a compact KiB summary, whose formatter was checked against this
complete dataset outside timing.

Compiler images and caches remain outside Git in
`/tmp/meh-codegen-overhaul/coro-loop-cache/compiler-builders-neon-independent`;
the initial stopped attempt is its sibling `compiler-builders-neon`. The record
adds build-cost coverage, not additional ABI, sanitizer or Linux execution
coverage. Those checks and the native fixpoint are recorded separately.
