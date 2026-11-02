# Script interpreter benchmark

`run.sh` measures the `mehc script` interpreter against the same source
compiled with the native compiler. `probe.meh` reads a generated fixture and
runs one of five modes selected by `SCRIPT_BENCH_MODE`:

| Mode | Work |
| --- | --- |
| `read` | read the fixture and report its length |
| `lines` | `strings.SplitLines` over the whole fixture |
| `scan` | a byte-index checksum over the whole fixture |
| `byteat` | a `strings.ByteAt` call per byte |
| `reader` | `io.BufferedReader.readLine` over the fixture |

Each mode runs interpreted and compiled with `/usr/bin/time` (wall clock and
peak RSS); the best of `REPEATS` runs is reported. The generated input is
`LINES` lines of 63 bytes, 4096 lines (256 KB) by default.

```sh
./run.sh
REPEATS=5 LINES=8192 MEH=/path/to/mehc ./run.sh
```

`tests/toolchain/script_memory_test.sh` runs the same probes as a bounded
regression: interpreted and compiled output must match, and the interpreted
peak RSS must stay below a generous ceiling when the host can report it.
