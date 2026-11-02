# Bound the next primitive-list read experiment

Read-only source audit; no backend change or performance result accompanies it.
The earlier calibrated profile attributes 9.13% inclusive CPU to byte copying.
That body is unchanged by the shared-search work, making it a bounded next lead.

Actual source inspection rules out a separate proposed string-byte call
optimisation: `arm64ExprValue` already emits checked string byte loads inline.
Do not add another lowering for work already present.

For list reads, `arm64ListIndexAddress` conservatively acquires a receiver
reference before evaluating the index. `arm64FinishListRead` preserves managed
results and releases the receiver afterwards. Stores and append-through-index
also use the address helper; their receiver must remain protected across later
value evaluation. Changing the shared `arm64OwnedListRead` predicate would be
unsafe for those paths and for managed results.

The backend already records ownership in `referenceSlots` and
`borrowedReferenceSlots`. Function preparation marks borrowed parameters, and
replacement/cleanup code uses those flags. Existing class-free validation treats
a registered reference slot with no borrowed flag as owning. Reuse this existing
proof rather than infer user-function effects or allocate a new summary map.
Require a local-name receiver, a matching registered list slot, no borrowed flag
and a primitive integer result. Reject fields, globals, temporary/nested owners,
managed/tuple/interface/float results, and any uncertain slot/type relation.

A local integer-name load is emitted as a register move or stack load. A small
closed syntactic index whitelist could start with integer literals, local integer
names and their addition/subtraction; reject calls, member access, globals,
ownership operations, unknown nodes and excessive depth. Confirm that accepted
expressions cannot trigger implicit ownership changes. Captures lowered to fields
remain excluded; do not assume all captured bindings are plain locals.

The existing `allocateLocals` policy is already disabled for debug/none/size,
debug-info, sanitizers and legacy/stack pipelines. An initial experiment may use
that gate to preserve those reference paths, without changing allocator limits.
Keep bounds checks, integer normalisation and failure ordering. Pass the read
decision explicitly through a read-specific address/completion path; do not
temporarily mutate AST flags or weaken global ownership classification.

First check existing receiver-replacement and coroutine-borrow coverage and add
only missing cases to a consolidated fixture. Require actual old/new semantics,
assembly fallbacks, policy checks and fresh self-hosting before controlled
compiler/programme comparisons. A generated-output change requires a backend
cache revision bump. Leave the current v20 source-library phase unchanged.

Future amd64 can use the same lifetime argument, but must prove it against its
own scope model, ABI and lowering. No runtime ABI change, ownership-effect
summary or virtual expression allocation is proposed.
