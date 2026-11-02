# Scheduler register-allocation audit

This is a read-only follow-up. No compiler policy, calling convention or stack
layout changes are part of the resume experiment.

## Native-stack opportunity

On Darwin ARM64, `meh_coro_worker_thread_entry` clears x28 before calling
`coroNativeWorkerThread`. The main entry similarly clears x28 before
`coroRuntimeMain -> meh_sched_run`. Both reach `coroWorkerLoop` on the native
thread stack. `coroWorkerRun` has only that loop as its current source caller.
Its worker, descriptor and scheduler-context addresses are plausible values
to retain in ABI-preserved registers across preparation and context switching.
`meh_ctx_switch` saves x19–x28 and d8–d15 into the scheduler context, then
restores them when the coroutine parks or completes. The scheduler stack is
not the coroutine image passed to relocation. This supports investigating a
proven native-stack entry/context property, with ordinary save/restore costs
included in measurement. It is not a justification for a runtime-module-wide
exemption or a function-name-only whitelist.

`arm64AllocateFunctionLocals` currently blocks preserved-register allocation
when a coroutine-enabled function contains calls. Runtime functions that had
calls before optimisation also retain that restriction. Thus these scheduler
functions inherit coroutine-wide conservatism despite their native callers.
The existing call-free allocation and bounded leaf inlining already cover
some short-lived scalar values; this proposal concerns values live across
calls, requiring a distinct proof.

## Boundaries that must remain conservative

- A native entry proof must cover every caller, indirect entry, exported bridge
  and supported target. `coroWorkerRecycle` is also called by
  `coroCancelCleanup` on a cleanup coroutine. `coroWorkerCancelRecycle` is also
  reached by cancellation outside the worker loop. Shared callees therefore
  cannot inherit a native-only property from one scheduler caller.
- `meh_coro_context_run` sets coroutine TLS before race entry and the switch,
  then runs race leave before clearing TLS. Its caller resumes on the saved
  native stack, but the bridge has deliberately mixed execution/TLS state.
  Context switching is an explicit effect, not an ordinary leaf call. Preserve
  x28, platform x18, hidden-result and argument registers, unwind information
  and target-specific race hooks.
- Source-level absence of suspension is insufficient. Generated prologues can
  call `meh_morestack` before body execution. They bypass growth when x28=0;
  when entered on a coroutine stack, nested calls can migrate it even if they
  never park. `arm64CoroutineStackInstructions` preserves incoming arguments
  around growth, and the emergency-stack bridge clears x28 only while growth
  policy runs. This is not a blanket native-stack guarantee for its callers.
- `meh_relocate_context` range-adjusts saved x19–x28 as possible pointers;
  arbitrary numeric values equal to an old stack address can be changed.
  Stack pointers and frame roots must follow relocation. ABI preservation
  alone therefore does not prove scalar identity across coroutine calls.
- Cancellation and collection teardown may invoke user destructors, re-enter
  cancellation or park. `coroCancelScheduleCleanup` deliberately schedules
  such work on a detached coroutine. Allocation/release, interface calls,
  externals and callback-bearing helpers need transitive effects; unknown
  callees keep conservative behaviour. Scheduler-side cancellation paths
  cannot make their shared cleanup helpers native-only.

## Precise call effects worth investigating

Use separate facts for ABI uses/clobbers, memory reads/writes, callbacks,
possible suspension, stack growth/relocation and context switching. A scalar
may remain in a preserved register across a fully proven non-relocating call;
a caller register also needs a proven clobber mask. Pointer carriers require
lifetime, alias and relocation evidence independently of scalar identity.
Mutable globals and descriptor fields cannot be cached merely because their
address survives a call: another worker or the resumed coroutine may mutate
them. Atomic loads and publication ordering remain observable.

Candidate areas are scheduler-exclusive loop/run bookkeeping and bounded
leaf helpers such as bootstrap-address lookup and raw field operations.
Direct call metadata could also make the physical-copy liveness pass more
precise: today `arm64CopyLivenessOperation` treats calls/unknown effects as
observing all registers, and `Arm64StackForwarder` forgets facts at boundaries.
Do not conflate dead-copy removal, memory forwarding and allocation proofs.

A separate compiler change must carry focused tests for caller contexts,
implicit growth, address-like scalar bits, pointers/frame roots, callbacks,
indirect calls, cancellation, ABI banks and protected configurations, followed
by self-hosting/fixpoint verification. Full coroutine recovery acceptance is
still outstanding. Fresh LLVM is the first performance checkpoint; Go follows.

## Inspected sources

- `stdlib/runtime/coro.meh`: worker loop/run/resume/recycle, scheduler entries,
  runtime main, cancellation cleanup and scheduling.
- `stdlib/runtime/context_bridge.meh`: TLS, race hooks and context transitions.
- `stdlib/runtime/coro_exec.meh`: preparation, descriptor reuse and relocation.
- `stdlib/runtime/asm/context_darwin_arm64.s`: native entries, context save/
  restore, relocation and emergency-stack growth.
- `mehc/arm64_coroutine_stack.meh` and `arm64_coroutine_policy.meh`: implicit
  growth and exclusions.
- `mehc/arm64_machine_locals.meh`, `arm64_machine_rewrite.meh`,
  `arm64_machine_cfg.meh`, `arm64_machine.meh` and
  `arm64_register_copy_liveness.meh`: allocation and current effect barriers.
