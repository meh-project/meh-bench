# Resolve sub-microsecond metadata lock timing

The diagnostic helper now uses Darwin `CLOCK_MONOTONIC_RAW`, matching the
[clock chosen by libc++](https://github.com/llvm/llvm-project/blob/main/libcxx/src/chrono.cpp).
Other platforms retain `CLOCK_MONOTONIC`. No production runtime or ordinary
benchmark clock changes. This improves measurement granularity, not application
throughput.

On this M1 Max, 200,000 consecutive reads per clock give:

Clock | Reported resolution ns | Zero deltas | Minimum positive ns | Deltas not divisible by 1,000
--- | ---: | ---: | ---: | ---:
MONOTONIC | 1,000 | 195,370 | 1,000 | 0
MONOTONIC_RAW | 42 | 108,842 | 41 | 91,158

Neither clock goes backwards. `clock-resolution.tsv` retains maxima too; these
are diagnostics under the current host load, not a read-cost benchmark. Mach
counter conversion can produce 41 ns increments despite reported resolution
42 ns. A zero short hold still does not establish zero work, and clock/lookup
instrumentation contributes to measured latency.

New reports use `MEHLOCKPROFILE 2` with required `clock_source` and positive
`clock_resolution_ns` metadata. The summary parser still accepts historical
version 1 reports. TSV summary columns stay unchanged. The runner preserves
metadata separately in `clock.txt`, and strict parsing rejects missing,
duplicate, unknown or malformed clock metadata.

Validation:

- The existing four-thread native accounting test produces exactly 40,000
  acquisitions and 40,000 paired wait/hold samples, with no untracked hooks or
  clock errors. Its report identifies the raw clock at 42 ns.
- Disabled instrumentation produces no output.
- Existing weighted aggregation and invalid-report tests pass; new cases cover
  both supported version 2 clocks, legacy version 1, and ten invalid metadata
  forms.

This checkpoint does not claim new full-workload lock profiles or comparable
old/new lock latency. Earlier 1,000 ns clock cohorts remain historical records.
Keep profiler changes separate from ordinary timing, and require independent
unchanged-workload comparisons before retaining a runtime optimisation.

The native source and test hashes, compiler version, raw report, parser log and
clock probe are retained. To reproduce the clock probe, compile its `.c.txt`
file with `clang -std=c11 -O2 -Wall -Wextra -Werror -x c`, then execute the result.
`check.sh` records the original task-local paths. No Linux execution is claimed.
