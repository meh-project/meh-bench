# Dynamic ARM64 emission audit

The current direct backend reproduces Redact's reported 2,555,440-byte dynamic
executable exactly in size. The pre-link assembly already defines 778 functions
whose names are exported by the installed standard library. Their retained code
occupies 1,325,488 bytes. This is a compiler emission-policy problem before the
linker; `.subsections_via_symbols` and linker dead stripping are both enabled.
Name overlap measures duplicated implementations, not ABI-compatible replacement
opportunities or guaranteed savings.

No compiler or application sources were changed. Application executables were
not run. Existing project binaries were preserved; control outputs, caches,
assembly, objects, link maps and full logs remain in an external evidence bundle.
Builds ran serially using the same cache18 compiler and installed dylibs, fresh
per-control caches, balanced/generic defaults and normal optimisation. Symbols
were retained for inspection, then stripped from copies for size comparisons.
No `--profile-symbols`, debug information, profiling or timing claims are used.

## Redact

| Metric | Direct build | LLVM diagnostic control |
| --- | ---: | ---: |
| Stripped executable bytes | 2,555,440 | 929,024 |
| Linked executable code bytes | 2,361,080 | 813,048 |
| Code symbols overlapping stdlib exports | 778 | 6 |
| Code bytes for those overlapping symbols | 1,325,488 | 19,996 |
| Code bytes in 360 matching named editor/TUI functions | 542,816 | 632,400 |

**The LLVM column is diagnostic, not an unmodified compiler build.** Two normal
LLVM attempts fail verification in `tui.decoderClearEvents`: assigning nil to a
class-list element produces `store i64 null`. The original IR and failure logs
are preserved. A copy changes only that invalid integer constant to zero;
LLVM verification, `globaldce,default<O2>`, llc O2 and assembly then succeed.
The resulting object is linked with the direct control's captured native C
objects, the same dylibs and linker flags. Neither this image nor the application
was executed. This isolates size/emission behaviour; it does not establish
semantic correctness or release suitability of the diagnostic image.

The diagnostic object uses a single LLVM module, not the default multi-shard
pipeline. Function attributes retain reserved x28 and CRC policy from the
compiler-generated IR. Named-symbol matching excludes anonymous functions,
inlined functions and unmatched generated helpers. Individual body sizes may
include alignment and LLVM inlining; this is not a runtime performance comparison.
The compiler's different private calling conventions also prevent treating equal
names as interchangeable machine-code entry points.

The overlap difference accounts for 1,305,492 of the 1,548,032 additional code
bytes (84.3%). Across the 360 matching application functions, the direct bodies
are 89,584 bytes smaller in aggregate, although individual direct bodies can be
larger. For example, `editor.handleEditorConfig` is 12,232 versus 8,960 bytes.
There is no evidence here for a uniform direct-code expansion explaining the
whole regression. The remaining 242,540-byte code difference is not attributed
solely to one cause; runtime copies, specialisations, helpers, inlining and
unmatched functions need separate accounting.

The main overlapping modules in the direct executable are crypto (631,072 bytes),
TLS (247,912), HTTP (188,872), deflate (47,328) and resolver (45,128). Redact's
syntax installer calls HTTP over HTTPS. The preserved assembly-reference path
reaches the syntax manifest coroutine, HTTP request handling and TLS handshake;
these dependencies have a source-level purpose. The defect is emitting eligible
library bodies into an external-library build, not merely discovering them.
The older supplied Redact archive is 943,792 bytes and the intermediate image
is 2,024,832 bytes. Those are different source revisions, so they are context,
not the controlled same-source comparison.

## SaDoS

The supplied old ARM64 executable is 545,424 bytes, with 417,316 bytes of code,
and embeds Meh libraries. The new dynamic executable is 623,904 bytes, with
494,768 bytes of code. The package script requests Linux/amd64 and Darwin/arm64
through `-T` and `-o`, without explicit optimisation or static flags. Its old
Linux binary is a separate architecture and is not a size control for ARM64.

A fresh direct dynamic build of current SaDoS sources reproduces the new file
and code sizes. The stripped copies differ in bytes near the end of the file;
no byte-identical executable claim is made. Its original binaries, source hashes,
compiler and library identities remain unchanged. Only 64 retained code symbols,
occupying 63,068 bytes, overlap stdlib exports: mostly deflate (41,044), strings
(8,808) and OS functions (6,004). It does not pull in the large HTTP/TLS/crypto
closure. This supports dependency-dependent duplication rather than a fixed
stdlib payload added to every executable.

## Before-object boundary

`build_ir.meh` sets LLVM's `externalStdlib` from the selected library path.
`compiler/irgen_decl.meh` emits stdlib declarations and suppresses corresponding
bodies when this is set. In contrast, `arm64_backend.meh` uses
`externalStdlibPath` at link construction, but its reachable-function emission
does not apply equivalent stdlib import selection. Its reachability walk follows
into those bodies before emitting `main.s`. The captured Redact object therefore
already contains the extra definitions.

This should be fixed at emission/import selection. A linker switch or more
stripping cannot substitute for the missing policy. Reusing exported entry
points must account for the direct backend's private return ABI, shared runtime
state, ownership, callbacks and coroutine boundaries. This audit does not revive
the earlier unsafe ABI/import experiment or promote any compiler change.

## Compiler self-build controls

Both controls build unchanged compiler sources with the same installed dylibs,
using a one-target temporary declarative descriptor. This preserves the ordinary
balanced compiler target policy while avoiding shared-library regeneration and
repository binary replacement. Both generated compilers pass the existing
reachability fixture through the frontend `check` command; this does not execute
the fixture or test the emitted program's runtime behaviour. Input/source/compiler/library hashes pass
before and after. A report-only main commit occurred during the LLVM run;
compiler and stdlib inputs remained unchanged. The direct control's post-build
driver stream failed after a temporary script was edited while Bash read it;
closing checks resumed independently without rebuilding. The failure and recovery
are retained. These are diagnostic size controls,
not three-generation correctness verification for a compiler change.

| Metric | Direct | LLVM |
| --- | ---: | ---: |
| Stripped executable bytes | 11,381,280 | 10,287,200 |
| Linked code bytes | 10,660,216 | 9,672,056 |
| Code symbols overlapping stdlib exports | 985 | 0 |
| Code bytes for overlapping symbols | 1,412,736 | 0 |

Unlike Redact's diagnostic LLVM control, **the compiler LLVM build succeeds
without changing its generated IR**. It uses one LLVM shard to bound worker
concurrency; the result is not a measurement of the default multi-worker build's
speed or memory. LLVM and direct linker defaults also differ, including function
starts and fixup metadata and the unnecessary C++ dependency on the direct path.
The LLVM assembly was regenerated from captured optimised bitcode using the same
llc O2/PIC/target policy. Reassembling it reproduces the captured LLVM object's
`__text` bytes exactly.

The direct stripped file size exactly reproduces the existing compiler's size;
its code section has the same size but a different hash. No byte-identical
compiler claim is made. SaDoS's fresh control, separately checked, does have
identical code-section bytes to the supplied new binary despite differing
whole-file bytes.

The compiler shows large individual body differences:

| Function | Direct bytes | LLVM bytes |
| --- | ---: | ---: |
| arm64ExprValue | 431,112 | 116,412 |
| compiler.scalarDeferInitializerType | 150,680 | 45,612 |
| buildDarwinArm64 | 276,896 | 175,164 |
| arm64ExprType | 86,272 | 30,416 |
| arm64EmitStatementSequence | 146,676 | 104,076 |

The matching table uses exact shared names plus an explicit main-module rule:
direct `_name` matches LLVM `_mehfn.mehc.name` only when both exist. No anonymous
LLVM method is guessed from addresses. Across all 1,439 matched functions, direct
code totals 4,724,448 bytes versus LLVM's 4,905,196; there are substantial
individual differences in both directions. The complete table preserves them.
Inlining, private ABI and unmatched helper differences still limit attribution.
The 1,412,736 bytes of stdlib overlap exceed the net 988,160-byte code gap;
removing overlap cannot be projected as an equal whole-image reduction.

### Repeated return cleanup

In `arm64ExprValue`, instruction counts independently agree with linked body
sizes: 107,778 direct instructions versus 29,103 LLVM instructions. Direct output
has 58,288 load/store instructions and 25,078 direct call sites, versus 11,134
and 5,427 respectively in LLVM. These are static counts, not executed counts or
all stack accesses.

Direct assembly names identify 13,517 calls to `strRelease`, 7,639 to `release`
and 1,194 to `listRelease`; LLVM has 1,014, 193 and 179 respectively. `retain`
counts are both 761. Assembly call-site totals were cross-checked against
independent disassembly instruction counts.

`arm64EmitDeferredReturn` invokes `arm64CleanupStrings` at each return; the
latter iterates all local slots and emits string/reference cleanup. Repeating
this function-wide cleanup across many early returns is a concrete source of
large emitted bodies. This does not prove every call is removable: many zero
slots are safe to release, and executed cleanup remains necessary for live
references. LLVM's dataflow and code-layout passes can reduce this cost; the
direct backend needs its own bounded treatment.

The next justified experiment is sharing provably identical return-cleanup tails
within a function, with exact guards for result preservation, defers, scopes,
pools, sanitiser hooks and coroutine cancellation registration. It should retain
all required cleanup and the current ABI. Path-sensitive lifetime elimination
would be a separate correctness change. No such optimisation is implemented or
promoted by this audit.

## Evidence retention

The application evidence archive contains 130 payload files, including pre-link
assembly/objects, original failing IR, the diagnostic IR diff, linker maps,
source and tool hashes, commands, analysis scripts and complete failure logs.
It was extracted separately and every payload checksum passed. Executables and
build caches are omitted; executable hashes remain in the evidence.

- Archive: `application-evidence.tgz`, 13,482,297 bytes.
- SHA256: `8ba510e704859e85702f08f771a5b1b7339df014b273cc87e9f3cac02e0163aa`.
- The archive is retained outside Git; the small derived tables are committed.
- Report table totals and closing application source/tool identities were checked
  independently. No runtime, throughput or memory improvement is claimed.

The compiler archive contains 95 payload files, including both assemblies,
original LLVM IR/bitcode, captured objects, source/tool identities, link maps,
comparison scripts, tables, check output and the driver recovery record. All
payload hashes passed after extraction into a separate directory.

- Archive: `compiler-evidence.tgz`, 80,851,157 bytes, retained outside Git.
- SHA256: `5d64341d28447e35237f21d941466bcc26a753cb8254172121b44125fac0d734`.
- No compiler code, cache revision, runtime ABI or application source changed.
