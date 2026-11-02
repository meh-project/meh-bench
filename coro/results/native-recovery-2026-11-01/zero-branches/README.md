# Full-word zero branches

This focused comparison uses the `2885c48e` compiler as `store` and the
subsequent full-word zero-branch change as `zero`. Both use identical current
runtime and benchmark sources. Built-in `int`, `int64`, `uint`, `uint64` and
`uintptr` conversions of literal zero can now feed a conditional zero branch
without spilling an operand or materialising a Boolean result. Same-named
bindings, other calls and unsupported conversions retain their evaluation.

All six embedded binaries were built before validation and timing completed,
with balanced optimisation, default arenas and dynamic workers. Each unchanged
workload then ran fifteen alternating pairs at one and ten workers. The
confirmation medians are:

| Workload | Workers | Previous (ms) | Candidate (ms) |
| --- | ---: | ---: | ---: |
| fanout | 1 | 36.033 | 33.611 |
| spawnlocal | 1 | 83.044 | 79.113 |
| pingpong | 1 | 353.450 | 339.093 |
| fanout | 10 | 104.532 | 106.075 |
| spawnlocal | 10 | 97.024 | 92.736 |
| pingpong | 10 | 445.687 | 433.959 |

The initial run had a slow first observation for each candidate workload at
one worker. Its complete samples and p95 values are retained in
[initial-samples.tsv](initial-samples.tsv) and
[initial-summary.tsv](initial-summary.tsv). A second complete run confirmed the
median improvements without repeating those outliers; no observations were
removed. [samples.tsv](samples.tsv) and [summary.tsv](summary.tsv) retain every
confirmation sample, p95 and maximum peak RSS. The ten-worker fanout median
increases by about 1.5%; dense-stack RSS remains essentially unchanged.

The current compiler passes the native machine corpus and independent Apple
and LLVM assembler controls, with C execution checks covering zero/non-zero
and high-bit integer inputs for all five conversions. The previous compiler
also compiles the updated producer successfully through native and LLVM
controls. Pipeline tests cover runtime behaviour, frame compaction,
conservative policies and selector rejection. Earlier failed test logs are
retained: the new C declarations initially differed from generated function
names by an underscore; the corrected control passes.

This does **not** constitute full recovery. The broader checkpoint latency
gaps still require investigation and final verification. Before this change,
a discarded atomic/helper-inlining trial enlarged `chanSendOwned` from 384 to
496 bytes and repeatedly triggered stack migration: local spawning increased
from about 87 ms to 737–760 ms at 100,000 tasks. The trial was removed, with its
patch, raw probes and CPU sample retained under the ignored evidence directory.
Neither larger arenas nor weaker stack checks were used.

`CHECKOUT` denotes the repository root in [binaries.sha256](binaries.sha256).
[inputs.sha256](inputs.sha256) identifies the compilers and changed sources;
[providers.sha256](providers.sha256) identifies the candidate's embedded
providers. Preserved build logs, binaries, stdout/stderr and rejected trial are
under `.bench-work/coro-native-recovery/` (`zero-*`, `store-*`, `atomic3-*` and
`rejected-atomic-inline.patch`). Build each workload with its preserved compiler:

```sh
MEH_CACHE_DIR="$CHECKOUT/.bench-work/coro-native-recovery/zero-cache" \
  "$CHECKOUT/.bench-work/coro-native-recovery/zero-candidate" build \
  "$CHECKOUT/bench/coro/meh/WORKLOAD.meh" --stdlib "$CHECKOUT/stdlib" \
  --static-runtime --static-stdlib -Obalanced --strip never --force -o OUTPUT
```

After all compilation finishes, [pair.rb](pair.rb) reproduces the paired timing
and closing binary checks using the preserved binaries:

```sh
ruby pair.rb "$CHECKOUT/.bench-work/coro-native-recovery" store zero FRESH_RESULTS
```
