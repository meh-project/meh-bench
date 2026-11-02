# Generated-program performance parity

These deterministic workloads compare balanced LLVM and direct Darwin/arm64
output from one compiler and the repository's matching standard library.
Build and validate first, then measure while the machine is idle:

```sh
bash darwin-arm64/performance/run.sh prepare /path/to/fresh/mehc /tmp/meh-runtime-parity
bash darwin-arm64/performance/run.sh measure /tmp/meh-runtime-parity 7 5
bash darwin-arm64/performance/run.sh compile /tmp/meh-runtime-parity 7 warm
```

For a source-matched optimisation comparison, pass a preserved baseline
compiler as the optional final argument to `prepare`. This builds a third
configuration, `baseline-direct`, from the same fixture snapshots, checkout
standard library, full runtime and flags. Both compiler executables are copied
into the output directory and hashed before building. Measurement rotates all
three configurations over seven samples; use fifteen samples when confirming
a regression. Preserve the baseline compiler's build log and source revision
separately: an installed compiler version alone is not a source identity.

For internal pipeline comparisons, set `MEH_PERF_CANDIDATE_PIPELINE` and
`MEH_PERF_BASELINE_PIPELINE` independently (for example, `neon` and `stack`
with the same compiler passed twice). `pipelines.tsv` records the choices.
The baseline defaults to its compiler's normal pipeline; candidate selection
also accepts `MEH_ARM64_PIPELINE`. LLVM uses its normal pipeline.

Use a fresh output directory for each comparison. Both builds use the full
static runtime and standard library. Set the runtime library search paths
required by your compiler installation. Preparation requires exact stdout,
empty stderr and exit status zero. Measurement alternates the backends over
seven samples of five executions, checking every execution and retaining raw
BSD `time -l` records, compiler/source hashes, binary sizes and independent
CPU, wall-time and peak-memory medians. Compilation runs outside measurement.
Each build's `build.stderr` also retains BSD `time -l` compilation CPU, wall
time and peak memory, including dependency preparation in its isolated cache.
These are cold build costs, separate from generated-program timing. Profiling
must run separately. The runner requires Darwin/arm64, `gdate` and `timeout`
or `gtimeout`. Wall timing uses nanosecond timestamps around each complete
batch, including timer/timeout launch overhead; `wall-ns` retains the raw
duration. CPU and RSS still use BSD time. Increase batch work when launch
overhead matters; nanosecond units do not imply nanosecond accuracy.
`assembly.tsv` counts executable instructions, memory operations, SP-relative
memory operations and calls; each executable's disassembly is retained for
frame and scheduling inspection. SP-relative accesses include local homes and
ABI transport, so the count is not presented as an exact register-spill count.

| Fixture | Work |
| --- | --- |
| `hot_loop` | 20 million bounded integer recurrence steps with a branch on computed state. |
| `float_math` | 20 million floating-point conversions, accumulations and feedback updates. |
| `string_scan` | Build 65,536 ASCII bytes and scan their runes 128 times. |
| `interface_dispatch` | Five million calls through an interface parameter to a stateful class method. |
| `numeric_arrays` | 512 maps over 4,099 integer and float32 elements, including an ordered float64 reduction and a non-vector-width tail. |
| `numeric_maps` | 1,024 independent uint64 XOR and float64 offset maps over 4,099 elements, followed by ordered checksums. |
| `numeric_calls` | 20 million iterations with integer and float64 values live across libc `llabs` and `fabs` calls. |
| `parse_records` | Parse 100,000 three-field decimal records with the standard text cursor. |
| `syntax_tool` | 1,000 complete formatter round trips through the tool's lexer, parser and printer. |
| `register_pressure` | Two million updates of twelve independent integer recurrences live across a libc call. |
| `width_branches` | Twenty million signed 8/16/32-bit and unsigned 16-bit conversions with data-dependent branches. |
| `aggregate_calls` | Two million nested three-word record argument/result calls. |
| `ownership_allocations` | 100,000 lists of sixteen class instances, with shared aliases and mutation. |

The additional expectations were calculated independently with Go. Pressure
uses multipliers 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37 and 41 modulo 65,521.
The aggregate checksum per iteration is `3*(i%251+i%127+i%31)+19`.
The allocation checksum is `17*sum(0..99999)+121*100000`.

`MEH_PERF_CPU` and `MEH_PERF_BASELINE_CPU` select each compiler's CPU (default
`generic`), recorded in `cpus.tsv`. The default flag is omitted so older
baseline compilers remain usable. `host.txt` records the host and fixed flags;
clock and thermal conditions must be recorded externally on physical Pi
hardware. Each build retains `sections.txt` from `llvm-size -A` and
`phases.tsv` in the existing self-host phase-summary column order. Section
sizes include BSS; they are not executable file size. BSD time's build RSS
does not isolate compiler memory from child tool memory. Programme peak RSS
is also not an allocation or live-heap measurement.

The `compile` mode rotates the same configurations over forced whole builds,
retaining wall nanoseconds, BSD resource records and phase summaries. Warm
samples reuse the dependency caches primed by prepare; cold samples each
use a new cache. These modes write separate `compile-warm` and `compile-cold`
directories and validate each executable outside its compilation timing.
Set `MEH_PERF_SAMPLE_RSS=1` only for a separate memory-profiling run: it samples
the compiler process and the simultaneous sum of its process tree in bytes,
including LLVM runtime builds. Those are sampled lower bounds on peak RSS,
not the sum of individual child peaks. Process-table access is required;
profiling adds overhead and its timings must not be mixed with unsampled runs.
Use a new prepared set to repeat a mode or change its sampling policy.

Expected integer/float/interface results were calculated with an independent
Go reference. Arithmetic and printed conversions stay within their declared
ranges. The string result follows directly from the repeated `abcaBC01`
pattern: `16384 * 128 * 1000000 + 621 * 8192 * 128 + 65536 * 127`.
The last term sums `repeat % 3` over repeats 0–127 for every rune.
These workloads supplement the existing scalar and collection measurements;
they do not prove universal performance parity.

The array expectation follows the explicitly bounded integer recurrence and
exact binary half-integer float sum; the record total is
`100000 * (123 + 456 + 789)`. The formatter checks its canonical output on every
iteration, including its second parse, before reporting completion. Existing
compiler self-build measurements remain in `selfhost`; scheduler
measurements remain in `coro` with eleven paired repeats.

`MEH_PERF_FIXTURES='numeric_calls'` selects just that fixture during prepare.
The selected set is retained in `fixtures.txt` for measurement; older prepared
sets without that file retain their original eight fixtures.

For `numeric_calls`, every floating-point update is an exact multiple of one
quarter and remains within exact binary64 integer precision. With `n=20000000`,
the floating-point total is `n*n/4+1=100000000000001`. Each complete group of 17
absolute residues contributes 72; the ten remaining residues contribute 37,
giving `84705877`. The `i & 3` contribution is `30000000`, and the checksum
starts at 1. Their final sum is `100000114705879`. The loop is a separate
function so its numeric homes can be studied independently of printing's
addressable argument pack. The initial implementation skipped allocation
because C argument loading creates a temporary SP alias; the
[initial measurements](results/numeric-calls-2026-10-17/README.md) retain that
fallback and its unchanged timing. The
[SP-relative argument-load follow-up](results/c-arguments-2026-10-17/README.md)
enables allocation and reduces the median from 240 to 170 ms in seven samples.
LLVM may replace the libc calls with intrinsics; the
comparison retains each backend's normal legal treatment of those calls.

For `numeric_maps`, XORing the same mask 1,024 times restores the original
integers, whose sum is `4099 * 4098 / 2 = 8398851`. Each float64 element receives
exactly 512, so the final ordered sum is `30723 + 4099 * 512 = 2129411`.

The [CPU/decode baseline confirmation](results/cpu-decode-confirmation-2026-10-19/README.md)
retains fifteen rotating samples for all thirteen workloads, a longer-batch
numeric-maps follow-up, seven complete builder pairs, independent phase and
memory profiles, size/frame observations and a binary-growth audit. Its cold,
warm and profiling observations remain separate.

Preparation and compilation now use the same active cache and output path for
all roles and samples. Separate dependency contents are moved into that path
before each build and restored afterwards; warm samples retain their role's
contents, while cold rows start empty. Cache/image moves are outside compilation
timing. Successful executables and caches keep their per-role/sample locations
for inspection. Failed builds preserve their active contents and emit no success
marker; inspect those before retrying in a fresh output directory.

This prevents generated runtime `__FILE__` strings and output metadata from
changing solely because a role/sample name has a different length. Earlier
role-path measurements remain historical evidence and must not be pooled with
these fixed-path cohorts. The same control should be used for future amd64
comparisons. Fixed paths improve comparability; they do not establish a compiler
speed, size or memory benefit.
