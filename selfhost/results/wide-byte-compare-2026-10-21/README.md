# Probe wide byte comparisons and REV

Disposition: experimental diagnostic only. No library or compiler change is
promoted from this probe. Wide comparisons help long scans in this generated
code, but setup costs make short inputs and early mismatches substantially
slower. These results do not justify replacing `binary.Compare` wholesale.

One LLVM-generated ARM64 image contains three ordinary lexicographic comparison
paths: raw byte loads; aligned 64-bit loads with bytewise resolution of a
differing word; and aligned 64-bit loads with byte reversal and an unsigned
comparison of a differing word. The last path emits two `rev` instructions and
an unsigned comparison. The byte control remains bytewise after optimisation.
Using raw accesses for every path distinguishes widening from removal of
high-level indexing/ownership work. Constant-time cryptographic comparison is
outside this experiment.

This is explicitly an **LLVM-generated ARM64 probe**, not a measured direct
backend improvement. The existing raw byte-swap API lowers through LLVM; the
direct backend still needs support before this implementation can be tested
there. The producer is the verified suffix third-generation compiler, SHA-256
`0efdc4a3e1b560786495c8a35a73a27d0bc37003751b05f6dc73db348c2146ed`.
Build settings: LLVM, full static runtime and standard library, balanced
optimisation, one worker/shard, symbols retained. No profiling/debug mode.

The word path only executes when both addresses are eight-byte aligned,
matching the current LLVM raw-load alignment promise. Other offsets fall back
to bytes. It reads complete words within the logical length and handles the
tail bytewise. Reversing words for lexicographic order assumes this measured
little-endian target; portable library integration must resolve target byte
order explicitly. The diagnostic does not expose a new public API.

A shared correctness matrix passed lengths 0–40, all 64 pairs of offsets 0–7,
every mismatch position, both comparison orders, bytes 0/128/255 and different
sentinels immediately outside the logical end. These sentinels check observable
results, not proof against every speculative or masked overread; no guard-page
test was performed. Timed workloads validate their result on every execution.
Volatile writes change compared data on each iteration to prevent invariant
comparisons being hoisted. Calls remain present in inspected machine code.

Twelve scenarios received seven rotating samples across all three paths:
252 timed processes and 36 warm-ups, all successful. No other build, profiler
or benchmark ran concurrently. The table reports median paired changes from
the same sample, rather than a ratio of separate medians. Negative is faster.

| Scenario | REV word path vs bytes | REV vs word/byte mismatch path |
| --- | ---: | ---: |
| 7 equal bytes | +77.55% | +1.57% |
| 8 equal bytes | +81.55% | +2.24% |
| 8 bytes, first mismatch | +77.88% | -4.05% |
| 8 bytes, last mismatch | +56.62% | -9.10% |
| 31 equal bytes | +53.61% | +1.83% |
| 4096 equal bytes | -28.33% | +0.06% |
| 4096 bytes, first mismatch | +78.89% | -4.61% |
| 4096 bytes, middle mismatch | -27.32% | -0.43% |
| 4096 bytes, last mismatch | -29.51% | -0.05% |
| 4099 equal bytes, including tail | -28.96% | +0.51% |
| Both pointers unaligned, equal | +0.46% | +0.11% |
| Differently aligned pointers, equal | +1.55% | +0.12% |

The long-scan benefit mainly comes from skipping equal words. Resolving a
differing eight-byte word with REV looks promising compared with bytewise
resolution inside the same wide function, but is still slower than the simple
byte control here. The wide function has a larger frame and additional tracked
local setup; the source probe is not an instruction-latency benchmark. A
threshold alone also cannot solve every long-input/early-mismatch case.

The seven-sample results are exploratory. Short processes include startup and
data preparation; no end-to-end application, compiler throughput, heap, peak
RSS or size improvement is claimed. Small differences remain unresolved and
are not promoted. Any production candidate needs lower setup overhead, direct
backend support, independent assembler checks, and the usual correctness and
paired performance gates against its immediate predecessor.

Reproduction: copy `main.meh` and `run.rb` into a fresh work directory; build
`main.meh` to `llvm` there with the settings above and the chosen verified
compiler, run `llvm verify`, then `ruby run.rb`. The driver records source,
executable and driver hashes and checks them again after timing. It writes
`timings.tsv`; use a fresh directory to preserve earlier observations.

The build command, with paths supplied for the fresh directory, is:

```sh
MEH_BACKEND=llvm MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_CACHE_DIR="$work/cache" \
  "$compiler" build "$work/main.meh" --stdlib "$stdlib" --runtime full \
  -Obalanced --strip=never --force --static-runtime --static-stdlib \
  -o "$work/llvm"
```

CPU selection used the generic default. Host model identification was denied
by the sandbox during this probe; the earlier same-host harness recorded Apple
M1 Max. Clock and thermal state were not sampled. No Cortex-A76 claim is made.
The local archive retains the diagnostic source/driver, executable, complete
disassembly, build log, raw timings, matrix result and identity records. All
13 payload files passed independent extraction and hash verification; archive
SHA-256 `4ce0cb56f06a938e3d934219b082e99e96c71f5e907fef860a0d21e63ce6a839`.
The completed dependency cache was removed afterwards. Together with other
ongoing evidence, the ignored work folder is about 419 MB, below 3 GB.

For future amd64, the equal-word skip and unsigned byte-order-normalised
comparison are applicable ideas, with that architecture's own byte-swap
instruction and load rules. No amd64 performance result is established here.
