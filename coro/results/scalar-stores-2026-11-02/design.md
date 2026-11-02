# Per-definition scalar-store trial

Baseline compiler: the retained call-contract experiment, with queued-hunt
commit 6257bd8b changing documentation only. No runtime source changes.

A diagnostic build (instrument.rb, audit-source/) reports ten dead definitions
in eight runtime functions after ordinary allocation. It does not change output
code. The concrete scheduler example is `coroWorkerLoop`'s `action = 0`: all
branches assign a fresh result before reading action. `chanRecv`'s initial
`src = 0` and `chanSelectRegister`'s initial `node = 0` have analogous branch
assignments. The remaining examples are numeric conversion/arithmetic helpers.

## Proof and scope

- Only the existing scalar scratch packing policy may request removal. All
  bindings/calls must satisfy that policy; roots/cancellation registration,
  unsafe/naked functions and incoming stack arguments remain excluded.
  Debug, profiling and sanitised code retain the old path.
- The complete emitted body must pass `arm64LocalCodeSafe`: no frame-address
  formation or FP access, no partial/unsupported stack accesses. Every selected
  home is an aligned full-width scalar with a consistent register bank. Unknown
  control flow, read-before-definition, budgets and failed analyses retain the
  existing representation. Non-eligible outgoing words remain pinned and are
  never treated as unobserved simply because they lack local loads.
- Slot liveness is independent of physical-register liveness and its call-read
  contract. A selected slot has no escaping address, no root/cancellation
  identity and no outgoing-argument role; no callee can observe that storage
  through a legal reference. Stack growth copies it but does not make a dead
  scalar value observable. Calls and all other operations are retained.
- Walk solved CFG liveness backwards. A full-word store is removable only when
  its definition is absent from the live-after set. Branch/loop successors are
  unioned; any path reading before overwrite retains the store. Dead stores at
  a normal exit are also unobservable in these non-escaping homes.
- Colouring, interference and spill packing run before this decision. Remove
  only stores whose final colour is a stack spill. Compute frame extent from
  every original rewritten access, including removed stores. Do not turn an
  otherwise unapplied allocation into an applied one. Thus register choices,
  slot offsets, saved banks, frame size, alignment and growth reservation stay
  identical to the existing allocator. Leaf expansion keeps its old entry.

## Independent checks

Typed cases use hand-written reference assembly and C execution: unconditional
and branch-dependent overwrites, one branch retaining the initial value, loop
carried values, terminal dead stores, implicit outgoing argument reads and
bit-exact floating-point payloads. Additional checks cover live values across
calls, address escape, partial writes, FP/incoming accesses, unknown control
flow, home budgets, protected modes, source immutability and unchanged frame/
allocation decisions. The original typed/reference corpus remains unchanged
for callers not requesting removal.

The inspected Boolean-normalisation opportunity removes repeated CMP/CSET
pairs, but needs a separate canonical-value and NZCV-liveness proof. Keep it
separate from this memory-definition experiment. Further slot reuse needs a
new interference/lifetime proof; this trial deliberately does not repack slots
after deleting a store.

## Observed code and next techniques

The rebuilt full provider drops ten instructions across eight functions. The
linked ping-pong binary retains three of those functions, each losing one store:
`chanRecv` (432 -> 431 instructions), `coroWorkerLoop` (426 -> 425), and
`fmtDecimalScale` (103 -> 102). Focused disassembly keeps stack offsets and growth
immediates intact; remaining differences are link-address/data relocations.
The full-provider counts, typed layout assertions and source structure support
the unchanged-allocation claim independently.

The next reuse experiment should rebuild memory interference after deleting
proved-dead definitions, first reporting whether any real frame shrinks. Existing
packing adds interference for original writes, including a write whose value is
never read. Removing such a write can free an overlap, but this trial retains
that old interference deliberately. Accept a follow-up only with per-home
lifetime/address-escape checks and outgoing/root/cancellation/alignment/growth/
relocation coverage. Do not generalise from the physical-register call contract.

Repeated CMP/CSET Boolean normalisation still appears in `coroWorkerLoop`,
including a constant false branch following the removed action initialisation.
A separate canonical-value and NZCV-liveness analysis may reach more hot code
than this ten-store provider cleanup. Keep it separate from frame repacking and
from the broad language zero-value and pointless-assignment hunts in TODO.md.
