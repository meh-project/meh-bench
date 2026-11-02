# Investigate scope tracking lifetime and block reuse

This is a private prototype checkpoint against committed runtime `c15895c0`.
At this checkpoint neither the reuse transformation nor the safety-only variation
is integrated. No ordinary timing comparison is claimed. The startup repair's
refreshed installation and
protection gate is separate and remains in progress at this checkpoint.

Follow-up: the [minimal lifetime repair](../scope-pop-lifetime-2026-10-18/README.md)
is now integrated with permanent regression coverage. The
[paired performance investigation](../scope-block-measure-2026-10-18/README.md)
rejects block reuse because of confirmed multiworker spawnwarm regressions.
The findings below remain the original diagnostic checkpoint.

The unchanged registered spawnwarm caller emits `coroScopePush`,
`coroScopeTrack`, `coroScopeDetach` and `coroScopePop` inside each spawn iteration.
The track allocates a 64-ID block; detach empties it, and pop frees it. Scope
records already have a bounded worker-local cache, but their tracking blocks
are repeatedly allocated and freed. Detach itself takes no global lifecycle
lock, so the opportunity here is local bookkeeping and allocator traffic.

The private candidate retains one empty tracking block with each cached scope
record. A reused record begins with that empty block; cache rejection and worker
cache draining release its chain. Only existing scope-record fields are used.
Normal pop joins all recorded children before freeing excess blocks, keeping
the chain intact across joins that can suspend. One empty first block remains
for reuse. Cancellation continues to release the chain rather than retaining
it. Cache capacity and registered IDs, joins, cancellation, argument transport
and publication policy remain unchanged by the prototype. These are intended
invariants requiring broader validation, not an acceptance claim.

## Lifetime counterexample

Current production `coroScopePop` frees each processed block without advancing
the scope record's first-block pointer. A later join can suspend, and owner
cancellation traverses that pointer. It can therefore revisit already freed
storage. The group-wait call at the end also receives a record whose block
pointer has not been cleared.

An isolated harness extracts the actual pop implementation and the candidate's
record-free helper, using actual raw buffers and mock join/wait/free/reclaim
hooks. The free hook tracks addresses rather than returning them to the real
allocator, so checking the chain does not itself perform a use-after-free. At
every potentially suspending join/wait boundary it checks that the record's
chain contains no freed address. Counts 0/1/64/65/128/129 reproduce invalid-chain
counts 0/1/1/2/65/66 on both native and LLVM. This is a deterministic lifetime
invariant counterexample, not an observed OS race or an end-to-end cancellation
crash. The initial harness's unsupported managed global was corrected to raw
tracking storage; the original compiler failure is retained.

Two private variations pass with zero invalid chains: a minimal safety-only
version advances the head before freeing each block and clears the tail/count
before group wait; the reuse candidate keeps the full chain until joins finish.
Candidate checks additionally verify the retained block is empty, all excess
blocks are freed exactly once, and final record disposal releases the retained
block and record exactly once. All 36 backend/variant/count cases pass with
zero managed leaks. Add permanent regression coverage and retain the minimal
safety repair before attributing performance gains to reuse.

## Initial integration and counter checks

Three caller objects match byte for byte between the runtime variants. Native
full-static balanced/NEON fanout, spawnwarm and numeric-leaf builds pass 32
zero-managed-leak smokes across workers 1/2/4/10 and both numeric families.
This is not broad concurrency, sanitizer or failure-path coverage.

Four separate instrumented spawnwarm diagnostics use 10K tasks at workers 1/4.
For one worker, raw allocation/free counts fall from 25,439/24,268 to
15,440/14,269: 9,999 fewer of each. Allocator lock acquisitions fall from 49,876
to 29,868. Corresponding chunk-map and direct-map/unmap counts match. Four-worker
counts show a similar reduction, with scheduling-dependent differences in other
work. Telemetry excludes allocations before enablement and perturbs execution;
printed benchmark times are retained as raw output but are not performance
measurements. No memory saving, lock-latency or throughput gain is established.
Retaining blocks may increase memory held by cached records and needs explicit
measurement.

The archived scripts identify compiler and source inputs, preserve raw logs,
private source variations, fixtures, caller disassembly, completion markers and
counter output. Generated binaries, full library copies and caches are omitted.
Follow-up work is the minimal lifetime repair, cancellation and cache-drain
coverage, then ordinary paired measurements against the repaired baseline with
KiB distributions and unchanged registered benchmark semantics.
