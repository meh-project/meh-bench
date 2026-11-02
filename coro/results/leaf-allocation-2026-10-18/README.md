# Numerical leaf allocation in coroutine programs

Retained Darwin/arm64 change: a coroutine-bearing program may allocate 64-bit
integer and floating-point locals in a call-free function. Previously the
presence of any coroutine disabled this allocator throughout the program.
Unsafe, naked, noreturn, shadowed, cancellation-root and coroutine-scope frames
retain their previous exclusions. Incoming stack arguments, escaping local
addresses and unrecognised frame uses also retain their existing fallbacks.

## Correctness boundary

The native context relocator range-adjusts saved GPRs as possible stack
addresses, including numeric scalars. Removing the whole-program guard without
another restriction would therefore be unsafe. The new eligibility check
rejects every `bl`/`blr` in the emitted parameter setup and function body.
The existing CFG rejects external tail branches and indirect control flow.
A qualifying function cannot suspend or grow its stack after assigning its
locals. Its entry growth check runs before allocation's prologue and locals;
register restores precede the return. The check is regenerated using the final
allocated frame, including preserved-register saves. Reserved registers and
the coroutine context ABI are unchanged.

The internal pipeline revisions become `locals-v3` and `neon-v2`, invalidating
affected artefacts while retaining the existing optimisation policy gates.
This phase enables existing allocation; it adds no new vector transformation.
The NEON suite confirms that default vector lowering remains enabled.

## Matched numerical comparison

Apple M1 Max, Darwin 25.6 arm64, LLVM 23.1.3, balanced NEON, full static runtime
and standard library. Baseline is the preserved verified native third generation
from the five-argument phase (`b7f20a77` compiler sources). Candidate is built
from `c1f5397a` plus this phase's source patch. Binary hashes are in
[`builders.sha256`](builders.sha256); complete compiler/stdlib input identities
are in [`verification/fixpoint-sources.sha256`](verification/fixpoint-sources.sha256).
Both report the existing automatic dirty development version; no version,
tag, installed toolchain or frozen source was changed.

The same [benchmark](../../meh/numeric_leaf.meh) runs four explicitly joined
tasks, each performing 16 million iterations. It checks the computed result.
Integer work accumulates through parallel swaps; float64 work accumulates in
its original order, without fast-math. The timed region includes spawn, work,
channel completion and joins. It uses ordinary dynamic workers; four tasks do
not demonstrate utilisation of ten workers. Input parsing and printing are
outside the timed region.

Eleven native pairs with an interleaved LLVM reference, rotating variant order
across rounds. Medians in milliseconds:

| Family | Workers | Baseline | Candidate | Wall reduction | LLVM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Integer | 1 | 191.393 | 90.051 | 52.9% | 40.397 |
| Integer | 2 | 144.834 | 68.877 | 52.4% | 30.388 |
| Integer | 4 | 142.830 | 68.718 | 51.9% | 30.450 |
| Integer | 10 | 143.584 | 68.354 | 52.4% | 30.533 |
| Float64 | 1 | 263.359 | 149.812 | 43.1% | 60.499 |
| Float64 | 2 | 198.184 | 112.260 | 43.4% | 45.689 |
| Float64 | 4 | 199.583 | 113.032 | 43.4% | 45.559 |
| Float64 | 10 | 198.502 | 112.516 | 43.3% | 46.161 |

Native peak RSS matches exactly in both families: 1,753,088 / 1,802,240 /
1,835,008 / 1,966,080 bytes at 1/2/4/10 workers. Both native executables are
374,976 bytes; LLVM is 331,936 bytes. There is no measured memory saving.
The integer frame grows from 224 to 256 bytes to save registers; the floating
frame shrinks from 64 to 48 bytes. These targeted loops remain slower than LLVM;
this is not a whole-program or general scheduler speed claim.

[`timing-hires/summary.tsv`](timing-hires/summary.tsv) retains medians, p95 and
maximum RSS; [`samples.tsv`](timing-hires/samples.tsv) also retains BSD resource
accounting. An earlier eleven-pair run used eight million iterations and only
BSD wall timing. Its coarse results are preserved under [`timing/`](timing/),
with the original input. The nanosecond benchmark was then added and rebuilt
before the confirmation; those are distinct collections.

The builders regenerate the runtime archive when their identities change,
even at the same physical cache path. Every complete object in the native
runtime archives matches, in order; see [`runtime-validation`](runtime-validation)
and the two member-hash manifests. Archive member timestamps are excluded.
No ordinary timing collection overlaps our builds, profiling or other timing
collections.

## Lifecycle recheck and noisy observations

Registered fanout and spawnwarm sources are unchanged. Their complete binaries
are not identical: imported leaf helpers also become eligible, including
`runtime.baseDigitVal`; addresses and local-label numbering change too. The
[assembly record](assembly/) retains both numerical functions and the fanout
object comparison. Fanout executable size changes 375,104 to 375,120 bytes;
spawnwarm remains 375,648 bytes.

At both 10K and 100K tasks and 1/2/4/10 dynamic workers, retain all native paired
collections: [eleven](control-timing/summary.tsv),
[fifteen](control-confirmation/summary.tsv) and
[fifty-one](control-long/summary.tsv) repeats. The initial eleven-pair set had
two-worker 100K fanout +32.2% and spawnwarm +6.8% median changes. Neither repeated
in the fifteen- or fifty-one-pair set. Several fifteen-pair tails also varied;
none exceeds +5% in the fifty-one-pair set.

The fifty-one-pair set then showed four-worker 100K fanout +9.5% in the median,
although its p95 improved 11.4%. That median had improved in both earlier sets.
A targeted [101-pair check](control-target/summary.tsv) of the **same binaries**
measured baseline/candidate median 46.439/44.983 ms and p95 66.342/66.949 ms.
The median change did not repeat, and the tail differs by less than 1%.
All earlier observations remain available. No timing sample was excluded.

This establishes no repeatable lifecycle regression above 5% in this acceptance
set. It does not establish an additional fanout/spawnwarm speedup. In particular,
four-worker distributions shift substantially between collections in both
variants. Their peak memory varies with scheduling; typical candidate changes
are one 16 KiB page, not a memory improvement.

## Verification and reproduction

- New regression: 32 executions across stack/locals/NEON/LLVM, 1/2/4/10 workers,
  private stacks and 1,280-byte arenas. Checks GPR/SIMD saves and restores,
  recursive/foreign-call fallbacks, channel parking and final-frame entry
  reserves. Zero leaks.
- Existing 69-case coroutine argument/FP/cancellation/reuse/stack/trace suite
  passes, as do allocation ABI, virtual-local unit and machine-pipeline suites.
- Existing NEON suite passes scalar parity, tails, overlap, alignment, IEEE bits,
  default selection, policy fallbacks and expected bounds traps. Its abort
  messages are the intentional negative bounds cases.
- Native three-generation fixpoint passes; second/third normalised SHA-256 is
  `8d9b1e46853cc8f04cf13eefade310bf153c17cae74633027534b460d8cab387`.
  Source guards match before and after. Frozen compiler builds current sources;
  frozen source hash guards also match.
- Numerical preparations check counts 1/100/101/8M across all three builders.
  Sixteen additional lifecycle checks at 1K tasks pass with zero leaks.
- All **3,194 ordinary executions** pass: 264 coarse numerical, 264 nanosecond
  numerical, 352/480/1,632 lifecycle and 202 targeted lifecycle observations.

[Verification logs](verification/), input copies, hashes, raw timing TSVs,
concatenated stdout/resource logs, and the actual collection scripts are
retained. Scripts record the private collection paths; adjust `root`, `out` and
compiler paths for a fresh run. Each collection's validation file counts checked
stdout and empty stderr files. The initial private build failed on the default
cache directory; it was rerun with a private cache. The initial benchmark used
the same local name for integer and float expectations in separate branches;
the preserved baseline rejected that spelling, so the names were made distinct.
Neither failed preparation is a measured sample or a suppressed compiler finding.

This phase has no new Linux execution, isolated SDK installation, debug or
sanitiser run. Earlier five-argument-phase coverage remains separate. No runtime
source or ABI changed. Remaining allocation, SIMD, ownership, calling-convention,
compiler cost and scheduler work stays open. Self-host builds above are
correctness checks, not additional compiler build-time measurements.
