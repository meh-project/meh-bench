# Bound stable class-field position queries

Start an isolated candidate from accepted main. Cache only the integer position
or negative result of `arm64ClassFieldIndex`, keyed by descriptor identity and
exact field name. Preserve the old linear helper as the fallback and independent
oracle. Do not cache SType, FieldInfo values or byte offsets: those remain live.
A descriptor's index is shared across aliases, while distinct descriptors with
the same spelling remain separate. Preserve first-match behaviour for duplicate
names. Nil descriptors return -1 without entering the cache.

Audit all StructInfo/FieldInfo writes and aliases, including shared layout/weak/
union helpers and any callable synthesis, before enabling. Current writes build
field lists during analyser/IR declaration collection; direct lowering receives
a completed registry. Verify field names and order remain fixed throughout this
backend invocation, rather than assuming mutable descriptor objects are frozen.
Both consumers resolve info through the state registry. Keep cached descriptor
identities live through that owning registry; no global pointer cache.

Use a total 1,024-query bound, including misses, with exact uncached fallback
at capacity. Enable only after initial registration. Default standalone states
remain uncached for construction/mutation; a phase-enable helper clears old
answers before use. Release state storage with its backend invocation. Do not
change the allocator's 64-local/8,192-operation limits or per-function storage.
No general ownership summary, virtual expression allocation, runtime/public ABI
or floating-point change belongs here.

Reuse the existing constructor/class-lookup image and actual-helper extraction.
Extend its table for descriptor identity, exact/missing/duplicate/nil names,
negative results, capacity and overflow fallback, disabled name/order mutations,
phase reset and current mutable type visibility through returned indices. Extract
actual FieldInfo and helper code; keep one direct/LLVM image, no new runner.
Existing field/callable/qualified/typed-shadow/ABI cases supply integration.

Require equivalent assembly before a short alternating full-compiler screen.
Compare the accepted symbol producer8178c9c4 with matching candidate flags, keep
cold separate, and extend promising observations to seven without repeating the
first cohort. Investigate suspected regressions with fifteen pairs; leave small
unresolved trade-offs experimental. Stop repeated unexplained invalidation or
equivalence failures rather than broadening the model.

Only a justified candidate proceeds to existing semantic/frame/lifecycle/gzip,
thirteen-workload identity/runtime controls, separate resource diagnostics and
three fresh static self-host generations at one pathname. No cache revision bump
for identical generated output; investigate differences before measuring. Keep
original baseline/LLVM evidence and individual workload outcomes. Checkpoint
verified steps promptly on main, keeping unaccepted compiler code isolated.
