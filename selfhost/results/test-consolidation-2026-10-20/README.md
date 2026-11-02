# Consolidate compiler test setup

The existing controller now runs selected core backend rows before one shared
helper matrix. Existing single-backend callers retain inherited selection. The
combined native/LLVM invocation preserves both core rows and every existing
native, LLVM and native-coroutine helper row, with labelled failures.

The complete affected family passes using the verified main storage compiler.
The tracing wrapper records **22 builds instead of 34** for equivalent dual-core
coverage: ten core builds and twelve helper builds, removing twelve repeated
helper builds. No wall-time percentage is inferred from that count. No test
driver or fixture was added or removed.

Three invalid parameter rows reject before compilation. Three table-driven
stub rows verify default inheritance, native/LLVM overrides and failure labels
without compiler work. A first one-off probe used zsh's read-only `status`
variable; the corrected probe passes. This was a probe error, not a controller
or compiler failure. Source/compiler identities remain unchanged through the
full affected-family run. The compiler itself was not changed, so unrelated
self-host and semantic suites were not repeated.

`build-calls.tsv`, `run.log` and the small parameter/failure tables preserve the
coverage evidence. Archived shell files are reproduction drivers, not new test
entry points. `inventory-counts.tsv` records the initial tracked `tests/` file
inventory; those are file counts rather than independent case counts.

## Repair the existing compound frame oracle

The old `_step` assertion rejects a valid frame needed to preserve `x19`.
Preserved predecessor and candidate disassemblies contain exactly the same 40
instructions. The fixture now includes an eligible scalar leaf, and its return
value contributes to the unchanged expected checksum. The same check entrypoint
still verifies frame omission there, frame preservation in the non-leaf caller,
arithmetic selection, no redundant division guard and direct ABI arguments without
stack staging. Those arguments may come from registers with `mov` or memory with
`ldr`. Runtime statuses are captured explicitly.

The verified compact main third-generation compiler passes:

```sh
MEH_VALIDATION_COMPILER="$COMPACT_MEHC" MEHC="$STATIC_WRAPPER" \
  bash bench/darwin-arm64/run.sh check_local_immediate_compound
```

`compact-leaf-verification.log` records success for both backends. Inputs and the
two original disassemblies are retained. The first fixture revision used a boolean
check that introduced a legitimate zero comparison and tripped the existing
whole-object division assertion; its failure log remains separate. Feeding the
leaf result through the checksum preserves that assertion. Compiler source did
not change; no compiler rebuild or self-host repetition was needed for this fix.

## Remove the repeated UBSan programme build

The existing UBSan controller now performs verbose direct-command inspection in
its minimum-literal row after the preceding safe-arithmetic row prepares the
runtime. The final duplicate safe-arithmetic build/run is removed. This retains
the warm-runtime condition: a cold static runtime legitimately uses LLVM, while
the programme itself must use `llvm-mc` without `opt` or `llc`.

The full affected family passes with the verified compact main third-generation
compiler. A tracing wrapper records exactly **16 builds, eight per backend, plus
one independent IR emission**. All runtime output/status, expected overflow/source
location/backtrace, minimum-literal IR and verbose command assertions pass. The
verbose minimum-literal log explicitly records a cached runtime archive and direct
assembly. No test entrypoint or fixture was added. No compiler source changed;
unrelated compiler builds and self-host checks were not repeated.

`ubsan-compiler-calls.tsv` and `ubsan-verification.log` retain the observed calls
and family result. The backend column records the selector environment; `emit-ir`
is the independent IR command. `ubsan-evidence.tar.gz` contains complete compiler
stdout/stderr and arguments for each call, the original/revised controller diff,
source/tool/compiler identities and reproduction drivers. Its extracted inner
SHA-256 manifest passes. Closing compiler-input, producer, tool and revision
guards pass. The original 17-row validation log uses the identical producer and
controller, and all fixture hashes still match. This is one fewer repeated build
and execution, not a measured compiler-throughput improvement.

Scalar-local-cache verification now explicitly selects the stack pipeline, so
its stack-home assertions test scalar caching before full local allocation.
The compound function's predecessor/candidate machine words are identical; the
old oracle confused frame saves with payload spills. Both branch assignments
must remain in the symbol slice, replacing the brittle `.L` display check and
subsuming the old single-assignment check. Direct and LLVM semantics and all
object assertions pass with the verified compact main producer. No compiler
change or additional test entrypoint. `scalar-local-cache-evidence.tar.gz`
retains both the original oracle failures and successful verification, producer
identities, source snapshots, the 22-word proof and reproduction commands. Its
extracted inner manifest passes.

The induction/state entrypoints now share their identical fixture preparation:
three actual compiler calls instead of six. Direct/neon and LLVM programme
semantics remain; only the home assertions select the stack pipeline before full
allocation. A small shared verifier accepts proven forwarded initial values,
uses numeric branch addresses for loop boundaries, and checks unit updates,
matching exit writes, no recurrent home access and the fifth stack target. Four
malformed actual-object mutations are rejected. The final complete two-family
run and source/producer/tool/revision guards pass. No entrypoint or fixture added.
The original zero-candidate failure and the predecessor's identical71-word body
remain in `loop-cache-evidence.tar.gz`; it is not rewritten as an original pass.
The archive's extracted manifest passes. `loop-cache-check.log` and
`loop-cache-build-calls.tsv` retain the final result and exact three-call trace.

The verbose-direct oracle now separates the programme from completed LLVM
static-runtime builds. The existing constant-branch family passes on both
semantic backends and direct verbose inspection with the main compiler. Six
real-log controls reject programme opt/llc, missing llvm-mc and unfinished runtime
blocks while accepting cold-runtime and programme-only traces. The earlier
candidate failure remains distinct. Raw traces, controls, fixture/source/tool/
producer identities and guards are in `verbose-runtime-evidence.tar.gz`, verified
after extraction; the adjacent log/table record the final controls. Programme
RSS was unavailable in this verification. No compiler or test entrypoint added.

The workload harness now builds at fixed active cache/output paths, moving each
role's independent contents outside the timed interval. The existing fixture
selection test also validates prepare/warm/cold isolation, identical stub images,
stale-active-image rejection and preserved build failures. The old harness fails
the new control. A separate one-fixture real control passes all nine builds and
executions; all six same-producer direct images match, and LLVM semantics pass.
No compiler speed/size/memory benefit or full-suite equivalence is claimed.
`performance-fixed-path-evidence.tar.gz` retains real raw records and hashes,
old-harness failure, control observations, source snapshots, and separate earlier
sandbox-permission/canonical-path-expectation failures. Its extracted manifest
passes; eleven executable payloads retain sizes and hashes. Successful stub
artifacts are cleaned, so their recorded tool-result observations are labelled
as such. `performance-fixed-path-verification.txt` records the real gate result.

## Reuse the constant-branch semantic build (21 October)

The existing constant-branch family now captures verbose output during its
normal direct semantic build and validates that same log with the existing
programme/runtime tool parser. LLVM keeps its original flags. The old controller
requested three compiler builds; the new invocation trace proves exactly two,
with -v only on direct. Both semantic outputs and both existing programme-memory
checks pass. Observed RSS is 1,523,712/1,785,856 bytes, respectively; these are
ceiling-check observations, not evidence of a RAM improvement. No fixture or
permanent test entrypoint was added or removed, and no wall-time saving is inferred.

The actual producer is the independently verified MADD v17 third-generation
compiler on its isolated branch. Main compiler sources remain unchanged at v13;
this is a test-controller change. Complete source, producer, driver, revision,
status and dirty-diff closing guards pass. The 29-file evidence archive was
extracted and every checksum verified. Actual compiler outputs and invocation
arguments remain available after the ordinary runner cleans its temporary files.
The reused verbose parser body exactly matches the version archived with its
six earlier real-log controls; those unchanged controls were not repeated.

The accompanying inventory distinguishes compile-time branch pruning from dynamic
integer/mask branches, condition declarations and branch-local lifetime tests.
Their different fixtures remain. Induction and loop-state checks still share
one three-build preparation, while immediate/compound checks retain their two
semantic builds and distinct object/frame check. This step removes only the
redundant verbose compilation. Unrelated compiler self-host and broad semantic
suites were not repeated for unchanged compiler source.

## Consolidate indexed-store verification (22 October)

The [indexed-store experiment](../arm64-local-list-stores-2026-10-22/README.md)
compiles existing string, indexed-list lifetime and integer-sort families together:
13 named tests / 183 checks per accepted native, accepted LLVM and candidate
native, using three programme builds instead of six. The independently useful
three-row byte-alias/overlap table is already committed in the existing fixture.

A temporary consolidated programme covers all integer widths, conservative
fallbacks and zero/negative-count behaviour in nine policy/backend builds. Those
same images run 13 bounds cases each; no per-case build or permanent entrypoint
is added. A failed shared backend oracle is preserved, accepted LLVM independently
confirms its existing source-first failure order, and only pending LLVM cases are
resumed. Existing native destination-first assertions stay exact. Policy equality
and eight fallback disassemblies reuse the same images without rebuilding.

The subsequent thirteen-workload gate uses three shared role caches for 39 matched
semantic builds, then reuses all images for seven rotating runtime samples. All
thirteen direct code/data comparisons match. A small apparent numeric-call
slowdown is checked with fifteen independent pairs using the existing three images,
without rebuilding or pooling cohorts; it is not confirmed. The existing loop/
frame inspection is also applied to the already-built bounds probe to prove that
its assertions exercise the changed store lowering. No fixture or permanent
entrypoint is added for either confirmation.

Promotion reuses the same consolidated 13-test/183-check family once with the
fresh normal-policy main compiler. Its synthetic runner explicitly exits, so its
successful output is not a runtime leak-report observation. The initial promotion
oracle incorrectly expects that report; preserve the failure and successful work,
then run the already-built authenticated standalone store probe with leak reporting
enabled. It reports zero objects. No successful build/family rerun or new fixture
is needed. Fresh existing allocation/frame, stack-migration, gzip and cancellation
families cover the remaining compiler-correctness gates before promotion.
