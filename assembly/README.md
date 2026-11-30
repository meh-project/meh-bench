# Assembly and optimisation benchmarks

Run `./asm-bench` from the benchmark checkout on an Apple Silicon Mac with
Rosetta, the current `mehc`, `mob`, `mehdep` and `mehprof`, and LLVM tools on
PATH. Set `MEHC`, `MEH_COMPILER_ROOT` and `MEH_BENCH_ROOT` to test another
compiler or checkout. `MOB`, `MEHDEP`, `MEHPROF`, `MLD`, `LLVM_BIN` and
`CLANG` override individual tools. The PE checks build `mld` from the compiler
checkout by default. Build and validation artefacts go under `/tmp/meh-build`.

```sh
dir=/tmp/meh-build/asm-baseline
./asm-bench build "$dir"
./asm-bench inspect "$dir"
./asm-bench inspect "$dir" --case stack --asm
./asm-bench inspect "$dir" --full-asm >"$dir/disassembly.txt"
./asm-bench run "$dir" --list
./asm-bench run "$dir" --json "$dir/run.json"
./asm-bench run "$dir" --target darwin-amd64 --opt size --quick --case stack --case returns
./asm-bench compare "$dir/run.json" /tmp/meh-build/asm-candidate/run.json
./asm-bench profile "$dir" --target darwin-arm64 --case channel --trace coroutine
```

`build` requires a new directory. It uses the same source tree, deployment
target, one worker and static Meh providers for the balanced and size builds.
Each architecture and mode directory contains the executable, emitted
assembly, build decisions, provenance and build log. `inspect` reads the
images without executing them. A code-section reduction below 1% is a lead
to investigate even if the executable shrank. Some functions can be inlined
or lack a linked symbol, in which case their linked byte count is unavailable.

`run` defaults to both balanced images and 15 samples. `--quick` uses three.
Each image also accepts `--list`, repeatable `--case`, `--count` and `--quick`
directly. Images verify their workload using fixed checksums and emit raw
monotonic nanoseconds as decimal strings in JSON. AMD64 detects Rosetta from
within its own process. `compare` checks target, optimisation mode, workload,
case definitions, execution mode and host before applying the seeded paired
median bootstrap interval by sample ordinal. File size, timing intervals and
the side-by-side native ARM64/Rosetta amd64 medians are advisory. Run enough
samples under comparable host conditions to interpret a timing signal.

`profile` builds a separate balanced executable with the full runtime and
runs one case with bounded memory or coroutine tracing. Select `--trace memory`
for allocation and ownership cases. The executable, trace and decoded
`mehprof` JSON are written in a new directory beside the balanced image.

```sh
./asm-bench check "$dir"
./asm-bench check "$dir" --target linux-amd64 --target windows-amd64 --target linux-arm64
./asm-bench check "$dir" --target linux-arm64 --guest-runner /path/to/guest-runner
./asm-bench throughput "$dir" --functions 256
```

`check` defaults to both Mac targets. It compares the shared native assembler
with LLVM MC, checks compiler assembly inputs on the Mac targets and leaves
object metadata and layout evidence in the reported directory. PE/COFF checks
are static. A guest runner receives the absolute path to the selected ARM64
ELF, runs it in an existing Linux guest, relays its stdout and returns its exit
status. Guest execution also needs `ld.lld` or `LD_LLD`. The scaffold `mas` is
reported as unsupported. Supply `--mas PATH` to check a compatible assembler
against the Darwin ARM64 LLVM references.

`throughput` accepts 16, 256 or 4,096 functions and defaults to 256. It times
standalone assembly, linking prepared Mach-O inputs and complete compiler
invocations. The cold invocation starts with a fresh cache and the warm
invocation uses the same cache and output path. It checks for a cached image
or reuse of the fixture assembly object followed by a relink. A changed `-D` value must
rebuild and change the fixture's result. PE archive and DLL links are timed
independently.
