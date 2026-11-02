# Scalar frame/slot follow-up

The current allocator already reuses non-interfering scalar spill homes;
this is not a proposal to add reuse from scratch. `arm64ColourLocals` checks
every member of each shared spill group, and `arm64PackLocalSpills` packs
remaining homes around pinned accesses. `arm64AllocateFunctionLocals` admits
runtime scratch only through `arm64RuntimeScalarScratch`, then
`arm64CollectScalarScratch` selects full-word GPR/SIMD accesses between
`scratchBase` and `cancellationTemporaryBase`. Conflicting banks, partial or
address-exposed accesses, roots/cancellation registration, unsafe/naked code
and indirect calls retain conservative treatment. Outgoing argument accesses
remain pinned because their reads are implicit at calls.

A concrete separate trial is per-definition dead-store removal for the
already eligible, non-address-taken scalar homes. Currently a home is dead
only when its total read count is zero (`colour == -3`). A home with one real
read can retain an earlier overwritten staging store; packing coalesces
homes but does not remove such individual definitions. Add memory-definition
liveness on the existing CFG and prove each removed store is overwritten on
all paths before a read or exit observation. Begin with the same full-word
homes and whole-function address-escape rejection; do not broaden that
eligibility in the first trial. Inspect scheduler/descriptor staging in
`coroPrepareRun`, `coroWorkerRun` and their callees to select an actual example
before changing production code. The call-aware copy trial changes no frame
sizes and supplies no proof about any of these stores.

Require independent slot lifetime, memory-use and address-escape tests,
including branch joins, loops, calls, partial writes, aliasing and outgoing
arguments. Preserve roots, cancellation records, alignment, frame/link saves,
stack-growth reservation and relocation. Compare explicit generated frame
sizes and staging loads/stores, then self-host and run coroutine correctness
and performance gates against the best verified compiler. Native-stack
register allocation, general incoming stack arguments, runtime arenas and
full recovery acceptance remain separate.

Generated control code gives two useful boundaries for that audit:
`coroPrepareRun` retains a 0x290-byte frame and copies its ninth incoming
argument from `[sp, #0x290]` to `[sp, #0x50]`; changing that incoming layout is
outside the next trial. `coroWorkerRun` retains a 0xa0-byte frame, stages
arguments in `[sp, #0x18]` through `[sp, #0x50]`, and writes the ninth outgoing
argument at `[sp]` before `coroPrepareRun`. Those outgoing writes are live even
without a local load. These are inspection targets, not established removable
stores; a future change must demonstrate a concrete dead definition first.

## Other techniques worth testing separately

- **Track canonical Boolean values.** The emitted `coroWorkerLoop` contains
  consecutive `cmp x0, #0; cset x0, ne` pairs after a comparison has already
  produced 0 or 1 (including the fast-scoped decision). A bounded known-value
  analysis could eliminate repeated normalisation. Prove the value fact at
  every join, and prove NZCV flags dead before removing comparisons; a
  `cset` does not itself overwrite flags. This has a concrete hot-loop example
  and needs no stack layout or call-effect change.
- **Split scalar live ranges at definitions.** Current virtual locals model
  one storage identity per stack offset. `arm64ColourCallFreeLocals` blocks
  that entire identity if any lifetime crosses an opaque call. Independent
  value lifetimes could keep short call-free portions in registers while
  spilling the portions crossing calls. This needs reaching-definition and
  join/loop proofs and must retain every relocation/ownership barrier. It is
  a more complex experiment than per-definition dead-store removal.
- **Eliminate argument staging only with an evaluation-order proof.**
  `arm64SimpleLocalCallArgumentsCode` already bypasses staging for at most
  eight matching scalar local/literal arguments. The general direct-call
  path evaluates and stores each argument, then reloads the ABI bank. In
  `coroWorkerRun`, the ninth argument calls `meh_coro_bootstrap_address`, so
  keeping earlier values in scratch registers across it is not justified by
  this trial's read contract. Reordering mutable loads across that call needs
  a separate memory-effect proof. This path runs only on initial preparation,
  so it is lower priority for established-resume ping-pong.

Recommendation: retain the small verified register cleanup, begin the queued
scalar-store/slot audit with a demonstrable redundant definition, and compare
its likely hot-path coverage with Boolean normalisation before selecting the
next implementation. Do not infer a speed-up from fewer static instructions;
retain raw timings and use separate size, correctness and latency criteria.
