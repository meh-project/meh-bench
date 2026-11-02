# Dead stores in scalar spill homes

Retain this bounded Darwin ARM64 cleanup under the user's revised criterion
allowing small positive changes. It removes ten instructions from eight runtime
provider functions, including three instructions in the linked ping-pong binary.
Correctness and self-hosting checks pass. Timing is essentially unchanged:
single-worker ping-pong improves 0.33% in the first set and regresses 0.02% in
the second. This demonstrates an instruction-count reduction, not a speed-up.

Baseline implementation: `583190aa`, with evidence in `016d93ec` and queued-hunt
documentation in `6257bd8b`. Implementation: `c6f3d75f`. Runtime sources and the
installed toolchain remain untouched.

## Change and proof

The existing scalar-home CFG liveness now identifies individual stores whose
definitions are dead on every successor path. Removal requires an already
eligible, full-word, non-address-taken scalar home that remains a stack spill
after allocation. The existing runtime packing policy and safety checks retain
outgoing arguments, roots, cancellation records, exposed addresses, partial
accesses and unknown control flow. Debug, profiling, sanitised, unsafe and naked
code keep the old path.

Register choices, interference, spill offsets, saved banks, frame extent and
growth reservations are computed from the original operations. Dropping a store
cannot enable a previously unapplied allocation. Calls and other operations
remain; the physical-register call-read contract supplies no memory-lifetime
proof. Legacy allocator entry points and leaf expansion retain their behaviour.
See [design.md](design.md) and [candidate.patch](candidate.patch).

The audit found redundant initialisations such as `coroWorkerLoop`'s `action = 0`
and `chanRecv`'s `src = 0`, followed by assignment on every branch before use.
The full provider loses ten stores across eight functions; three affected
functions are linked into ping-pong: `chanRecv` (432 → 431 instructions),
`coroWorkerLoop` (426 → 425) and `fmtDecimalScale` (103 → 102).
[Provider counts](provider-codegen.tsv), [linked counts](codegen.tsv), focused
disassemblies and [focused.diff](focused.diff) retain the evidence. Other focused
differences are link-address/data relocations; frame and growth immediates match.

## Measurements

Rebuilt control, candidate and fresh LLVM executables for unchanged ping-pong,
select, fanout and local-spawn workloads with isolated providers, balanced
optimisation, static linkage, default arenas and dynamic workers. All compilation
and correctness validation finished before timing. Each set contains eleven
alternating orders at MEHPROCS=1 and 10, or 264 executions. Local spawn itself
disables extra workers. No timing samples were excluded.

Candidate median change relative to control (negative is faster):

| Workload | Workers | First set | Second set |
| --- | ---: | ---: | ---: |
| pingpong | 1 | -0.33% | +0.02% |
| select | 1 | -0.00% | -0.62% |
| fanout | 1 | +0.70% | -1.65% |
| spawnlocal | 1 | -0.21% | -0.74% |
| pingpong | 10 | -0.20% | -0.73% |
| select | 10 | -1.23% | -0.14% |
| fanout | 10 | +0.92% | -1.17% |
| spawnlocal | 10 | -1.64% | -2.35% |

Single-worker ping-pong medians are 258.929 → 258.076 ms and
255.776 → 255.837 ms; fresh LLVM controls are 182.774 and 181.233 ms.
[Comparison](comparison.tsv), [first set](first/summary.tsv) and
[second set](second/summary.tsv) include median, nearest-rank p95 and peak RSS,
with raw samples alongside. Eleven-sample nearest-rank p95 is the maximum.

Ten-worker fanout initially shows a 5.65% peak-RSS increase. The required
additional 21 alternating pairs resolve that signal: median +0.53%, p95 +2.33%
and RSS -0.85%. No other initial configuration exceeds the 5% regression bound.
See [follow-up comparison](regression-comparison.tsv) and
[follow-up samples](regressions/samples.tsv). The original 5% speed-up gate would
fail; retention follows the user's subsequent instruction to keep positive
cleanups despite little timing change.

## Verification and profiling

- Complete typed-machine corpus with native and LLVM producers, independent
  assembler/reference comparisons and C execution. New cases exercise branch
  joins, loops, later reads across calls, terminal stores, outgoing arguments and
  bit-exact floating-point values. Source immutability, unchanged layout,
  protected policies and conservative fallbacks are checked.
- Native arena stress, migration, frame roots, select, cancellation, scoped
  close and state transitions pass. The combined native/LLVM argument suite's
  69 executions pass with zero leaks. Scalar-inline protected modes, context
  ABI, stack growth and relocation checks pass. The unchanged LLVM backend's
  complete runtime suite was not repeated separately; the previous experiment
  records that pass.
- Three compiler generations from frozen sources pass, with normalised
  second/third SHA-256
  `2b9d947c706171feff2f8df9f4ba84624c44d8a49a9b81d1f1ce76ff6d6498be`.
  Verified third-generation raw SHA-256 is
  `414b2a4a208be39b4aeba1a9df7826ae1db7b9aeb5524a45d4ed16e5a71de878`.
- Source/compiler/provider/binary hashes match before and after timing and
  after profiling. Compilation and runtime execution bounds are separate.

Focused CPU sampling ran with approved process-inspection access. The first
control capture contained no stacks; it is retained and an extra pair was
collected. Five control and six candidate captures contain 41–64 thread samples
each. None contains `coroPrepareRun` or `coroPrepareStart`; these short captures
do not establish a causal latency improvement. [Counts](profile-summary.tsv) and
raw captures are retained.

`SOURCE` denotes the checkout and `EVIDENCE` its ignored
`.bench-work/coro-scalar-stores` directory, which retains frozen sources,
compilers, providers, binaries and original logs. Definitions, hashes, validation
output and original-log hashes are archived here; no binaries are committed.

## Next techniques

Recompute memory interference after proven-dead definitions are removed, first
reporting whether any real frame shrinks. Existing packing still accounts for
those original writes. Require fresh lifetime, address-escape and relocation
proofs before changing slot reuse. Repeated Boolean normalisation in
`coroWorkerLoop` is another concrete experiment, requiring canonical-value and
NZCV-liveness proofs. Both remain queued in TODO.md alongside the broader
safe-zero-value and pointless-assignment hunts. General incoming-stack argument
changes, native-stack allocation, runtime arenas and full recovery acceptance
remain outside this trial.
