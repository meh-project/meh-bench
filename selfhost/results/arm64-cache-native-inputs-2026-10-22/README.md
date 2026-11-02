# Include resolved native inputs in artifact validity

Fix a confirmed ordinary build-cache bug before adding an earlier runtime lookup.
Resolved assembly and C implementations outside the source workspace were absent
from the artifact's input list. Editing a function from returning 17 to returning
23 could report a cache hit and leave the executable returning 17. The independent
[baseline reproduction](../arm64-runtime-cache-ceiling-2026-10-22/README.md) confirms
both implementation forms on the accepted compiler.

The eight-line compiler change appends resolved native asset paths to the existing
source list, using its existing duplicate-membership map. Their bytes now enter
the same content key as workspace and loaded Meh sources, before cache lookup and
publication. No instruction lowering, language/runtime ABI, linker policy or
backend cache revision changes (ARM64 23, LLVM 2). This fixes direct native inputs;
it does not claim complete transitive C header/preprocessor dependency tracking.

## Verification

Extend the existing transitive-cache family with a shared cold/hit/edit table for
external C and Darwin/arm64 assembly. It checks actual return values and unchanged
cache hits. The original transitive Meh-module checks remain. Use explicit static
libraries throughout this family so it does not depend on installed shared images;
its initial unchanged setup failed to find compatible libraries, before reaching
the regression. Hosted dynamic build defaults remain unchanged.

The amended family demonstrably fails on the accepted compiler at `c edited:
stale native implementation`, then passes on the fixed compiler under both direct
ARM64 and LLVM. The earlier standalone reproducer is replayed once for exact
before/after evidence: both corrected changed builds now print **23**. Future
regression coverage uses the consolidated permanent family; no new runner is added.

The existing static-runtime cache test also becomes a two-row loaded-Meh/assembly
input table. It passes unchanged-output-directory reuse, concurrent cold callers
(one compilation and one hit), optimisation separation/restoration, changed runtime
Meh source and changed runtime assembly. The existing pipeline cache family passes
stack/neon archive sharing, policy separation and invalid selector rejection.
Original labelled logs and source/tool/producer identities are retained.

Three fresh static self-host generations pass at one consistent active-cache
pathname, using fresh contents every generation. Second and third have identical
normalised content. Timings 43/44/43 seconds and 130 seconds total are gate
diagnostics, not throughput samples. The final normal-runtime compiler is
8,956,672 bytes with SHA-256
`ef32c5c2cd07d1d514b5d5325d131c5d9b545a48b15628a485734389b88bad2d`.
The symbol-preserving verification producer is 9,732,208 bytes, SHA-256
`d7eada70fb54a80d75abdc128dbedbcc8acef238fc959ee61ed9e7e956f1c45c`.
Both stay in the owned evidence folder; the root/installed compiler and unrelated
mld binary are untouched.

The changed compiler driver's buildItems entry frame grows 3,248 to 3,280 bytes.
This is a 32-byte compiler-local frame cost, not a programme frame or whole-stack
measurement. Symbol producer file size equals the predecessor's. Exact loaded
section counts are in `compiler-costs.tsv`; source/diagnostic paths differ between
these producer builds, so their small section difference is not an optimisation
saving. No compiler throughput, peak-RAM or programme-runtime improvement is
claimed for this correctness fix. The unaffected lowering/runtime families are
not rerun; focused native/LLVM cache controls and full static self-host verify the
changed compiler-processing path.

## Evidence and next step

The source patch is relative to main `6453eda1`; complete compiler/library/script
hashes, test definitions and gate producers identify the tested state. Verbatim
fixture-generating controllers and permanent test snapshots are committed under
`definitions/`, with provenance in `source-definitions.tsv`. Measurement tables
have `measurements.sha256`; archive bytes/size/SHA are indexed by the shared
[external inventory](../raw-archives.tsv). Large raw evidence stays outside Git.

All 220 files pass independent sequential extraction, size/SHA, PAX/link identities,
complete inventory, gzip-trailer and closing-original checks before retirement of
completed caches and duplicate images. The precise receipt is `retired-paths.txt`.
Both current fixed compiler producers and raw observations remain. Restore those
paths before replaying historical manifests. Temporary programs and stage copies
remain recoverable in the external archive.

The runtime frontend ceiling remains a separate unpromoted diagnostic. Proceed
with a validated early dependency lookup only after preserving the now-correct
native input membership, compiler/tool/flag identities, directory additions and
resolution shadowing, locking and conservative fallback. The same invalidation
fix and validated-dependency principle apply to future amd64 LLVM/direct builds;
no amd64 performance claim follows from these ARM64 measurements.
