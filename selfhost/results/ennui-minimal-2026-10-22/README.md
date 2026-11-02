# Minimal Ennui object/linker diversion

This follows accepted bounded class fallback optimisation `a2ee37aa`, measured
4.2683% less compiler build time with unchanged workload output. No further
optimisation precedes this diversion. ABI, startup conventions and Ennui memory
handling remain separate work.

## Include mld in the compiler distribution

The root distribution plan declares `mld` alongside `mehc`, `mehshape` and
`meh-tools`. Compiler-directory install/package commands resolve to that plan;
the compiler-only source plan stays single-target for self-builds with `-o`.
The legacy stage-1 bootstrap record is unchanged: its stage-2 install hand-off
owns the complete distribution. A multi-target plan now rejects a single
output override before compiling any target, preserving existing output files.
No new target-selection syntax is introduced.

Tests run serially against a staged repository; root and installed compilers
are untouched. The existing package-layout body passes default compiler install,
generic install and default/custom-prefix archives, including executable `mld`
and shared runtime/stdlib assertions. Its bootstrap setup alone is replaced by
an authenticated fresh compiler to avoid two redundant compiler rebuilds. An
initial attempt used a static test producer without companion libraries; its
root compiler/mld install passed, then generic dynamic-library discovery failed.
Staging the freshly built companion libraries beside the producer resolves the
setup; original failure and complete successful run remain.

Additional compiler-directory install and package controls include all four
binaries; installed and extracted `mld --help` both pass with dynamic libraries.
The first source-directory install omitted the force flag while changing cache
roots, and correctly refused an existing library. Its corrected forced install
passes; no overwrite policy was weakened. The ambiguous-output canary is rejected
with the expected diagnostic and no compiler/library/output mutation.

Three normal static generations, fresh cache contents at one pathname, pass the
second/third content fixpoint. The first generation was already freshly built
from the identical staged compiler inputs, so it is reused. Current normal
producer SHA-256:
`f53f5c78e720d2fceed502914b66424204283685d9528596cbca0961fd501ec5`.
FreeBSD cross-package rows remain optional and are skipped without configured
sysroots; no new cross-platform acceptance claim is made.

Raw evidence is `.bench-work/evidence/ennui-minimal`. Inactive historical symbol
working images are retired only after authenticating their complete promotion
archives and independently verifying each extraction by size/SHA/full stream
consumption and closing original. Exact images remain archived, all normal
thirds and current/immediate symbol producers remain working files. Restore
historical paths before old profile or manifest replay. Work-folder usage stays
below 3 GB.

The following step completes Ennui/Cortex-A76 POOKA output and exercises the
existing `mld` ENCL linker with a minimal `int64` return programme.

## Compiler POOKA output

`mehc build entry.meh -T ennui/arm64 --cpu cortex-a76 --format pooka -o entry`
now writes `entry.pook`. The existing default emits `entry.encl` through
`pooka.Link`, the same implementation used by `mld`. Runtime selection remains
`none`, entry `mehfn.Entry`, and legacy minimum-ABI metadata 2. No startup,
calling convention or memory-management implementation is added.

A compiler-private, bounds-checked binary adapter consumes the temporary ELF64
AArch64 relocatable object produced by `llc -filetype=obj`. It retains u64 sizes,
symbol values and signed addends without passing them through JSON. POOKA's
encoder selects the smallest representable layout; all three existing layouts
keep their own field ranges. This route uses `opt` and `llc`, with no external
assembler, object inspection/conversion tool or system linker. The standalone
ARM64 architecture module and native object emission remain future work.
Hosted lowering and backend cache revision 22 are unchanged; freestanding
outputs are not reused through the hosted artifact cache. `none/arm64` retains
its legacy ENCL writer.

| Verification | Result |
| --- | --- |
| Actual private adapter, direct and LLVM | Pass; zero leaked objects |
| Independent LLVM assembler reference | All supported relocation families, symbol/section remapping and signed addends pass |
| Field limits and malformed objects | Full u64 BSS/symbol values, minimum i64 addend, malformed fields and every truncated prefix pass |
| Cortex-A76 `int64` returns | `42` and `0x1122334455667788` pass independent header/instruction checks |
| Compiler ENCL versus `mld` | Complete images identical for both fixtures; 160 bytes each |
| Failure controls | Existing object preserved; wrong target/runtime and unsupported debug information rejected |
| SDK decoder and linker | Independently accept both compiler objects; linked CODE matches our legacy ENCL exactly |
| Existing POOKA suite | All three layouts, limits, malformed input, relocations, both backends and mob/mld pass |
| Existing freestanding ELF suite | Pass |
| Legacy `none/arm64` ENCL | Code and metadata match except the existing minimum-ABI 1 versus Ennui 2 field |
| Static self-host | Three fresh generations; second/third fixpoint and frontend control pass |

The first independent entry evaluator incorrectly assumed a frameless leaf
and no trailing functions. Inspection found the ordinary frame record and the
existing unconditional freestanding `memset` fallback, not a POOKA conversion
expansion. The corrected evaluator checks frame setup/restoration and exactly
the entry's move-wide/return sequence; unrelated trailing code is not executed.
The code segment is 128 bytes and the legacy header 32 bytes. Removing the
unused fallback is a separate size opportunity, not included here.
An initial negative test used unsupported `-g`; the correct `--debug-info`
rejection passes. A resumed build also correctly refused an existing object;
its original images were retained before replay. Passing adapter/compiler/tool
builds were reused for the remaining assertions rather than rebuilt.

Normal static compiler size changes from 8,872,256 to 8,939,872 bytes (+67,616)
with the added object adapter and POOKA encoder/linker dependency. All three
new generation files have that size. This is a feature cost, not an optimisation
or a new compilation-speed/RAM claim. Retained normal third SHA-256:
`3b693e3d017d48ca085a28cd34b82c81ea71a598289db3128791c71d562c454b`.

The user supplied the new SDK during verification and chose to finish POOKA
first, then implement ENCL revision 3 separately. Ennui's canonical JSON and
source files are authoritative for terminology, constants and definitions.
Revision 3 adds chunk framing and a mandatory build identity, places read-only
constants in CODE, uses one image base, and removes legacy page/fixup caps.
The SDK was read only; independent decoder/linker execution wrote solely to
our evidence directory. No kernel or SDK build was run, and no execution on
Ennui hardware is claimed.

Complete adapter/build/self-host/end-to-end/SDK evidence archive SHA-256:
`a59883bfc271093cd4fb9d5e2ae3e976a6692f43d095034b6ad222408d931649`.
Every payload was independently extracted by size/SHA with full stream
consumption and closing originals before completed caches were retired.

The legacy comparison initially required complete byte equality; its sole
difference is the expected target-specific minimum-ABI field (1 versus 2).
The final control checks that field explicitly and compares every other byte.

The existing public POOKA suite passes once, serially, covering both backends,
all layouts and field limits, overflow/promotion, deep wrappers, malformed
objects, relocation boundaries, `mob` and `mld`. The existing freestanding ELF
suite also passes. Their exact source snapshots and complete logs are archived
as SHA-256
`d258f63e6ad14ae6c6256a0647d9de9cd5d90b374c76382a6e5b7f0eab1fda27`.
That archive's first driver completed verification, then attempted to retire a
cache which these controls never created. No files were removed; independent
closing extraction verification passes and the receipt records the setup error.
Work-folder usage after verification is approximately 2.72 GB, below 3 GB.
