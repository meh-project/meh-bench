# Metadata lock diagnostics

Run separately from ordinary timings:

```sh
coro/lock-profile.sh /absolute/path/to/mehc /absolute/path/to/stdlib /tmp/new-lock-profile
```

The Darwin/arm64 runner copies the standard library into the new output
directory and instruments that copy's metadata spinlock functions. The
production runtime is untouched. It first checks concurrent native accounting
with four threads, then builds private copies of the registered fanout and
spawnwarm benchmarks against that runtime. The copies link the native helper
once and add an ignored zero-address hook before benchmark setup; their task
and scheduling logic is unchanged. It runs dynamic worker counts 1, 2, 4
and 10 at sampling rates 128 and 1024. Ordinary scheduler statistics are off.

Each shared metadata lock has a separate record, classified as state,
wake, arena, slab, descriptor pool or statistics. Object-local locks are
excluded: tracking their allocation history would exhaust a bounded table in
spawnwarm. The hooks count
successful acquisitions, failed CAS attempts and polling iterations. Timer
selection hashes a counter per category and native thread, avoiding fixed
intervals that could alias periodic growth or batching. Sampled wait time
starts before acquisition; sampled hold time starts after acquisition-hook
bookkeeping and finishes before release-hook bookkeeping. Native queue locks
are outside this metadata sampler; use the CPU and scheduler profiles for
those paths. The fixed table supports 512 distinct addresses. Addresses reused
for successive objects aggregate into the same record.

`MEHLOCKPROFILE 2` records identify the clock and its reported resolution,
alongside sample counts, total nanoseconds and maxima
for wait and hold time. Divide totals by their corresponding sample counts
for means. `summary.tsv` combines addresses of the same kind using weighted
means and the largest observed maxima. No samples means unavailable, rather
than zero latency. The runner rejects table overflow, clock errors, incomplete
reports, unpaired samples and inconsistent totals. All logs and source hashes
are retained on failure; final hash checks reject changes to the tools,
compiler or staged standard library. A final `DONE` file indicates success.

Darwin uses `CLOCK_MONOTONIC_RAW`, following
[libc++'s steady clock](https://github.com/llvm/llvm-project/blob/main/libcxx/src/chrono.cpp).
The portable helper retains `CLOCK_MONOTONIC` elsewhere. The runner saves the
clock metadata in `clock.txt`; the parser also accepts historical version 1
reports without clock metadata. Reported resolution is not a guarantee about
measurement overhead. On the measured M1 Max, consecutive reads of the former
Darwin clock advanced in 1,000 ns steps; the raw clock reports 42 ns resolution
and shows positive steps down to 41 ns. Short holds can still round to zero. Keep old
clock cohorts separate when comparing latency estimates.

The hooks add calls, counter traffic and stack pressure. Clock and lookup
overhead also affects observed waits and holds, and pauses from pre-emption
are included. Compare the two sampling rates before choosing an experiment.
Hooks and counters remain on every acquisition even at sparse timer rates;
agreement between rates does not prove unperturbed behaviour.
Do not treat these times as uninstrumented lock latencies, or compare the
instrumented program's printed runtime, migration counts or RSS with ordinary
benchmark figures. Require separate, unchanged-workload paired timing runs
before retaining a runtime change.
