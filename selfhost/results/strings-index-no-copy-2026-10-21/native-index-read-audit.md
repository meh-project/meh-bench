# Separate native lowering lead: primitive list reads

Read-only audit, not implemented or measured. The unchanged copyStringBytes body
remains a profile-backed target after the raw-source candidate fails script
validation. A compiler-local change could preserve that script-safe source.

arm64ListOperationOwned currently conservatively owns all releasable list
receivers outside manual functions. arm64ListIndexAddress acquires that owner
before evaluating the index, and arm64FinishListRead releases it after loading
(and retaining managed results). The same address helper is also used by stores
and append-through-index; do not weaken its shared ownership predicate.

A bounded proposal is a READ-ONLY fast path for primitive integer elements,
local-name receivers and syntactically primitive indices (integer literals,
local integer names, selected integer arithmetic with no calls). Keep all bounds
checks and integer normalisation. Exclude TSAN, managed/tuple/interface/float
results, expression/field/global/nested receivers and all indices with calls,
member access, ownership operations or unproven nodes. Do not infer effects of
user functions. Keep ordinary ownership for stores: RHS evaluation may replace
the receiver even when the index itself is a literal.

Pass an explicit read-context decision through address generation and completion,
or use a small read-specific helper; never change AST flags temporarily or change
the globally shared arm64OwnedListRead classification. Prove local ownership and
scope lifetime before implementing, including capture handling. Existing call,
rebind, temporary receiver, managed result, bounds and coroutine cases must remain
conservative. Match direct/LLVM semantics and fresh self-host, then measure
compiler and individual programmes, frames, loaded bytes and memory. Any backend
output change requires a cache revision bump. This is not a proposal for
ownership-effect summaries or a runtime ABI change.

Future amd64 may use the same source-local lifetime proof but needs its own
lowering and register/address constraints; no amd64 result is established.
