# Next bounded work from the accepted profile

First audit primitive indexed-store lowering for the same stable owning-slot
conditions already used by the accepted indexed-read optimisation. The hot byte
copy helper retains/releases its destination on every iteration despite both
indices and the RHS being simple integer arithmetic/indexing. Determine whether
the existing owning slot already protects that destination for the whole store.
Do not remove parameter cleanup or assume arbitrary RHS expressions are harmless.

If the local proof holds, prototype it separately from epilogue rewriting:

- Limit it to proven compatible integer storage and stable owning local slots;
  preserve floating-point lowering, borrowed/field/temporary owners, unsafe bodies,
  checked arithmetic and existing debug/sanitiser/size/legacy fallbacks.
- Preserve destination-index checking before RHS evaluation, exact bounds failures,
  signed/unsigned normalisation, alias/overlap behaviour and owners replaced by
  calls or closures during index/RHS evaluation. No interprocedural ownership
  summaries, public syntax-node changes or runtime ABI changes.
- Reuse the existing indexed-list lifetime family, integer-width/sort and strings
  cases. Batch any genuinely uncovered alias/trap/side-effect cases. Add no new
  permanent entrypoint merely to exercise the same behaviour again.
- Bump the ARM64 cache revision if output changes. Run relevant direct/LLVM
  semantics and three-generation static self-host with fresh stage caches at one
  pathname. Compare against the immediate accepted producer; measure all thirteen
  workloads individually, compiler throughput, kernel memory, frames and sizes.
  Confirm suspected regressions with fifteen pairs. Promote only a clear useful
  benefit; stop rather than forcing a difficult lifetime proof.

The alternate compiler-processing lead is epilogue text finalisation: pre-allocation
replacement alone is 2.56% of root CPU, compaction's removal another 1.77%.
Consider emitting the existing compiler-owned marker directly where safe, then
finalising after frame decisions. Keep exact predecessor handling for opaque
assembly, declined allocation and every unsupported/policy path. Require strict
unchanged output before compiler-cost measurements. Keep this a separate step.

For memory, first inspect ownership of the large source/analysis and assembly
structures exposed by phase samples. Samples do not prove those objects are
unnecessary. Preserve public Node defaults, compact fields and current lifetime
rules; do not revive the previously measured small buffer/write changes unchanged.

Future amd64 can use the same stable-owner store proof and avoid formatting then
reparsing frame text, with its own aliases, partial writes, ABI and unwind rules.
No amd64 gain is measured. Architecture-module/object-emission integration remains
a later phase; LLVM-specific optimisation stays lower priority and WASM deferred.
