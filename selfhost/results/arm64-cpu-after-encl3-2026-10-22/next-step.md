# Next bounded allocation screen

Start with the compiler's unconditional statement-level debug-location append.
For non-debug builds `arm64DebugLocation` immediately returns the empty string,
yet `strConcat` allocates and copies the complete existing function body. Fresh
call-site attribution assigns 0.895% root CPU to that concat alone, with further
retain/release and call preparation outside it. This is a concrete redundant
allocation with a small proof surface, not a promise of a useful speed-up.

Guard this append with the existing debug-info flag, keeping debug behaviour
exact. Verify strict unchanged assembly and fixed-source output before timing.
Reuse the existing DWARF and compiler/lifecycle families; add no new runner.
Run a short immediate-predecessor screen. Prefer a clear gain above 1%; do not
extend an unresolved marginal result indefinitely. A one-line gain with no
correctness/size/memory cost can be retained, but it does not close the larger
performance categories. If it is uninteresting, stop the experiment promptly.

Only a promising screen proceeds to seven alternating complete-build pairs,
separate phase/kernel/tree diagnostics and three-generation static self-host
with fresh caches at one pathname. Preserve original baseline and LLVM controls,
individual workload outputs/regressions, debug/sanitiser/size policies and
conservative limits. Code generation should stay identical, so no cache revision
change is expected; investigate any emitted-output difference before measuring.

The next larger compiler-processing lead remains epilogue construction. The
fresh pre-allocation and compaction scans together cost about 1.75% root CPU;
final replacements add about 0.74%. Avoid producing then removing compiler-owned
frame text only with exact fallback restoration and proof for inline assembly,
allocation declines, frame changes, coroutine transitions and every policy.
Keep this separate from the debug append. Do not alter runtime ABI, object
storage, virtual expression allocation or ownership-effect summaries.

Instruction processing remains material: allocation wrapper 9.32%, forwarding
7.55%, decoded facts 4.67%. Pure liveness is only 0.14%, so deeper graph colouring
has weak evidence. Any ordered-fact or layout-cache proposal must preserve
mutation/frame invalidation, unknown text and the 64-local/8,192-operation bounds.
The earlier MIR-inspired principle of sharing facts and avoiding repeated
representation construction remains relevant; these weights are not predicted
savings.

Assembly processing is 6.51 seconds of the separate 34.08-second build. The
approved standalone ARM64 encoder/decoder/validator/formatter module is therefore
a substantial pipeline target. Implement and hammer it by instruction family
before compiler integration. Native object writing remains separate from
architecture relocation semantics and compiler allocation. Assembly output stays
available by flag. Keep Linux/BSD bring-up and WASM outside this bounded step.

For RAM, require evidence of unnecessary ownership before clearing structures.
Kernel root peak is 851 MB; periodic phase samples miss a transient. No heap or
allocation-count measurement exists yet, and release-after-peak changes may not
lower the kernel peak. Do not repeat the small piece/write experiments unchanged.

Future amd64 can skip disabled instrumentation construction and avoid reparsing
or rebuilding frame/instruction representations too. Its register views, tied
operands, calls, flags, spills and unwind rules require independent proofs; no
amd64 performance claim is made.
