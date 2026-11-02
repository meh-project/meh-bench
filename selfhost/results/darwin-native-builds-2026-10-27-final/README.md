# Darwin ARM64 compiler/library build reference

Measured source: `caefba79`. The frozen builder is the third static self-host
at compiler-source revision `643a95d7`, SHA-256
`1835956e72565479c5d837c53b9f4f263e4578c117c5ae98337baeb0cde25627`.

These are complete `mehc` project builds with required library work, using
Apple ld. Auxiliary tools (`mehshape`, `meh-tools` and `mld`) are excluded.
The source snapshot and builder identities are fixed throughout all 28 samples.

| Build | Cache | Total | Runtime | Standard library | Compiler + controller |
| --- | --- | ---: | ---: | ---: | ---: |
| Static | Cold | 70.18 s | 4.60 s | Embedded | 65.33 s |
| Static | Warm | 67.83 s | 1.99 s | Embedded | 65.85 s |
| Dynamic | Cold | 87.06 s | 6.03 s | 25.19 s | 55.90 s |
| Dynamic | Warm | 51.96 s | 6.04 s | 25.18 s | 20.76 s |

Seven samples per cell. Component medians are independent and may not sum to the total median.

| Build | Cache | Total range |
| --- | --- | ---: |
| Static | Cold | 69.75–72.97 s |
| Static | Warm | 66.36–69.48 s |
| Dynamic | Cold | 86.56–89.04 s |
| Dynamic | Warm | 51.89–52.76 s |

Apple M1 Max, 10 CPU cores, 32 GiB RAM; macOS 26.7.1, SDK 27.0 and deployment
target 15.0. Automatic native Darwin/ARM64 generation, NEON pipeline and the
compiler project's default balanced optimisation. `MEH_TRACE_PHASES=1` is enabled.
No other compiler or sanitiser jobs overlap measurement. `CC`/`CXX` are unset,
`PATH` contains only system directories and external LLVM tools are poisoned;
no poison log is produced.

Seven complete pairs alternate static/dynamic order. Each mode starts with an
empty Meh cache and absent outputs, then repeats the same unforced command with
its cache retained. OS filesystem caches remain warm. Static warm builds reuse
the runtime archive and regenerate the compiler. Dynamic warm builds reuse the
compiler in all seven samples while rebuilding both libraries. The warm rows
therefore include actual build work.

Library costs are complete `meh-library` spans, including analysis, cache
validation, generation and linking. Compiler/controller is residual process wall
time, including plan evaluation, source/provider/tool checks and any compiler
emission. Static standard-library code is embedded in the compiler and has no
separately measured archive cost.

Every emitted compiler runs outside its source tree and matches its mode's
normalised compiler content. Before/after source manifests are identical.
All 28 formal samples complete successfully. Comparisons with the stable
compiler in `dist/` remain deferred.

Individual measurements are in [samples.tsv](samples.tsv); conditions and tool
identities are in [metadata.txt](metadata.txt) and
[tool-identities.txt](tool-identities.txt). The [source revision](source-revision.txt)
and [input hashes](source-inputs.sha256) identify the frozen source.
Definitions are retained in [measure.sh](definitions/measure.sh) and
[summarise.rb](definitions/summarise.rb). Regenerate the tables with:

```sh
ruby definitions/summarise.rb samples.tsv
```

[Raw evidence](evidence.tar.gz) contains every per-cell log and version result,
the exact builder, final generated dynamic compiler and both libraries, source
manifests, definitions and payload checksums. It is retained outside Git and
registered in [raw-archives.tsv](../raw-archives.tsv), with its checksum in
[SHA256SUMS](SHA256SUMS). Independent extraction verifies every payload checksum
and runs the retained compiler, confirming that it loads both retained libraries
without loader-path overrides.
