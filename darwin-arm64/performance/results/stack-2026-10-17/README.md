# Guarded arm64 stack pipeline rebaseline

Host: Apple M1 Max (10 cores, 32 GiB), macOS 26.7.1 / Darwin 25.6 arm64,
LLVM/Clang 23.1.3. Baseline compiler source: `0ac88928`. Candidate source:
`60ab5d7d` (`MEH_ARM64_PIPELINE=stack`, default at that revision). Compiler
executables were preserved and hashed in `compilers.sha256`. Fixture and
standard-library sources are identical across configurations. Builds use
`--runtime full --static-runtime --static-stdlib -O balanced --force` with
isolated caches. Compilation, profiling and protection tests are outside timing.

`run.sh prepare CANDIDATE OUT BASELINE` prepared and checked seven fixtures on
candidate direct, baseline direct and candidate LLVM. `run.sh measure OUT 7 5`
collected seven rotated samples, each containing five checked executions.
`medians.tsv` and `samples.tsv` contain wall/CPU seconds and RSS bytes.
`prepare.tsv` records executable sizes; `assembly.tsv` counts executable memory
instructions, including runtime code. `cold-builds.tsv` records single cold
builds, including runtime preparation; these are not repeated compiler-speed
measurements and their build order was not interleaved.

| Fixture | Baseline / candidate median (ms) | Candidate LLVM (ms) |
| --- | ---: | ---: |
| hot_loop | 98 / 98 | 128 |
| float_math | 70 / 72 | 96 |
| string_scan | 26 / 28 | 28 |
| interface_dispatch | 68 / 68 | 164 |
| numeric_arrays | 92 / 94 | 92 |
| parse_records | 36 / 34 | 204 |
| syntax_tool | 86 / 86 | 160 |

The apparent string regression exceeded 5%, so the exact prepared executables
were rerun with fifteen rotated samples of twenty executions for string_scan
and parse_records. The measurement runner was copied with only the fixture list
restricted and its repository directory fixed; all source/binary/hash/output
validation and timing logic remained intact. `confirmation-samples.tsv` and
`confirmation-medians.tsv` preserve that run. String wall medians were
27.5 / 28.0 ms (+1.8%), with equal 25.5 ms CPU medians. Parsing was
35.5 / 34.0 ms (-4.2%), with 33 / 32 ms CPU medians. The initial >5% string
regression did not reproduce. Short process timings include launch overhead
and BSD time quantisation. These data do not establish a broad runtime gain
or universal LLVM parity; numerical changes are small and the whole formatter
workload is unchanged. Median peak RSS remains about 2.2 MiB.

The separately paired registered coroutine measurements show substantial gains
from avoiding oversized frames, recorded in `bench/coro/efficiency.md`. No
runtime fast-path change is included in this codegen baseline. Native bootstrap,
three static self-builds with identical normalised second/third outputs, debug
source checks, ABI/ownership matrices, the memory suite and ASan/UBSan/TSan
checks passed. The broader direct acceptance run also exposed a static-runtime
closure-symbol collision; it remains a separate correctness repair, and the
entire acceptance suite is not claimed to pass at this revision.
