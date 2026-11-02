# Darwin ARM64 compiler build reference

Measured source: `4207af01`. Builder SHA-256:
`91bc62865068911956284a58619ee6e8d62e0df4a637779adac6c0f082b4ed5b`.

These are complete `mehc` project builds, including required library work.
They exclude `mehshape`, `meh-tools` and `mld`. Later correctness fixes are
tracked in the verification history; these measurements identify this revision.

| Build | Cache | Total | Runtime | Standard library | Compiler + controller |
| --- | --- | ---: | ---: | ---: | ---: |
| Static | Cold | 70.47 s | 4.65 s | Embedded | 65.79 s |
| Static | Warm | 67.50 s | 2.00 s | Embedded | 65.50 s |
| Dynamic | Cold | 87.74 s | 6.05 s | 25.42 s | 56.27 s |
| Dynamic | Warm | 52.42 s | 6.08 s | 25.41 s | 20.86 s |

Seven samples per cell. Component medians are independent and may not sum to the total median.

| Build | Cache | Total range |
| --- | --- | ---: |
| Static | Cold | 69.60–71.66 s |
| Static | Warm | 66.31–68.55 s |
| Dynamic | Cold | 85.99–89.38 s |
| Dynamic | Warm | 51.71–52.63 s |

Apple M1 Max, 10 CPU cores, 32 GiB RAM; macOS 26.7.1, SDK 27.0,
macOS deployment target 15.0. Automatic native Darwin/ARM64 generation,
NEON pipeline and the compiler project's default balanced optimisation.
`MEH_TRACE_PHASES=1` is enabled. No other compiler or sanitizer jobs overlap
these measurements. External LLVM tools are poisoned; no poison log is produced.

Each pair alternates static/dynamic order. Each mode starts with an empty Meh
cache and absent outputs, then repeats the same command with its cache retained.
OS filesystem caches are retained. Builds are unforced. Warm static builds reuse
the runtime archive but regenerate the compiler. Warm dynamic builds reuse the
compiler executable in all seven samples, while conservatively rebuilding both
libraries. These warm measurements therefore include substantial build work.

Library columns use complete `meh-library` spans, including analysis and cache
validation. Compiler/controller is residual process wall time, including source
analysis, provider/tool checks, wrapper preparation and any compiler emission.
Static standard-library code is embedded in the compiler; it has no separately
measured archive cost. Component medians need not sum to the total median.

Every generated compiler runs from outside the source tree and matches its
mode's normalised compiler content. Input manifests match before and after the
run. Two failed harness preflights are excluded. No comparison with `PATH` or
`dist/`, and no build-speed improvement over an earlier compiler, is claimed.

Individual cells are in [samples.tsv](samples.tsv), conditions and builder
identity in [metadata.txt](metadata.txt), source identities in
[source-inputs.sha256](source-inputs.sha256), and the post-run Apple tool
inventory in [tool-identities.txt](tool-identities.txt). Retained definitions are
[measure.sh](definitions/measure.sh) and [summarise.rb](definitions/summarise.rb).
The measurement definition preserves its original paths and requires the
recorded source archive, builder and poison prefix. To regenerate the table:

```sh
ruby definitions/summarise.rb samples.tsv
```

[Raw evidence](evidence.tar.gz) retains all per-cell logs, the exact builder,
the final generated dynamic compiler and libraries, manifests and definitions.
It is stored outside Git, registered in [raw-archives.tsv](../raw-archives.tsv),
and authenticated by [SHA256SUMS](SHA256SUMS). An independent extraction passes
every payload checksum and runs the retained compiler.
