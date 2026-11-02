# Chunked ENCL revision 3 linker

This follows POOKA compiler output `9c26b140`, as the user's separate next
step. Ennui's SDK JSON and source files are authoritative; exact inputs are
pinned in `sdk-inputs.tsv`. This adds no runtime, startup or ABI implementation.

`pooka.LinkChunked(objects, entry, minimumABI, buildIdentity)` emits revision 3.
`mld --format encl3 --build-id ID --entry SYMBOL --abi N -o FILE OBJECT...`
exposes it. Build identity must be nonempty and opaque; ABI metadata is 1–4.
The existing `pooka.Link` and default `mld --format legacy` retain v1/v2
compatibility. Compiler-produced ENCL remains legacy until its separately
verified integration step; existing compiler POOKA output already works with
revision 3 through `mld` or the SDK linker.

Symbol resolution, entry checks, immutable source-object handling and relocation
validation are shared. Revision 3 applies page-aligned image-relative addresses
to instruction relocations and emits only data-pointer loader fixups. It rejects
absolute instruction targets and load-time text fixups. Segment sizes and chunk
lengths fit u32; alignment is limited to the SDK's 4096-byte image-base guarantee.
The legacy one-page and 256-fixup bounds apply only to the legacy writer.
Sizing checks include all chunk headers and odd-byte padding before allocation
of the final container. POOKA itself retains all three existing format ranges.

No new test runner is added. Existing public linker and private sizing families
share their established fixtures, builds and failure labels. Unchanged format
limit/large-record families are not repeated from the preceding complete suite;
the changed linker, new writer and CLI are exercised directly.

| Verification | Result |
| --- | --- |
| Existing layouts, malformed input, relocations and legacy linker assertions | Direct and LLVM pass |
| Full-runtime linker runs | Both backends report zero leaked objects |
| New shared-base layout | CODE sizes 4092, 4096, 4100; 8192-byte DATA, 9000-byte BSS and 300 fixups pass |
| Independent SDK differential | All six complete images match byte for byte: 17172, 17176, 17180 bytes per backend |
| Framing | First 20-byte HEAD, revision/ABI/architecture/reserved/entry fields, odd BUID padding and exact outer extent pass |
| Representable bounds | Full u32 BSS emits without backing allocation; u32 aggregate/outer overhead and fixup-length overflows reject without giant allocations |
| CLI | Three revision 3 images match API fixtures; missing build ID rejects without output; default legacy image stays identical |
| Private size family | Direct and LLVM pass existing u32/u64 tests plus new ENCL bounds |

The first linker run used automatic runtime selection, whose binary did not
include leak reporting. Its semantic assertions passed; the zero-leak gate
correctly failed because no report appeared. Rebuilding with explicit full
runtime makes the native and LLVM lifecycle checks pass. The original result
is retained; an absent report is not treated as zero leaks.

The static test `mld` is 454,352 bytes. It is not compared with the previous
222,208-byte dynamically linked distribution image: those linkage policies
differ. No throughput, programme runtime or RAM benefit is claimed for this
format feature. Hardware/kernel execution is not claimed. SDK files were read
only; the independent host linker wrote exclusively into the evidence folder.

Raw evidence is `.bench-work/evidence/encl3`. Completed working images from
previous steps were retired only after authenticating their complete archives,
independently extracting every selected payload by size/SHA/full stream, and
closing original/archive/tool guards. Superseded first/second compiler images
also match the retained accepted third after whole Mach-O normalisation. Exact
originals remain archived; restore historical paths before replaying old guards.

Three fresh normal static compiler generations at one cache pathname pass the
second/third whole-Mach-O content fixpoint. Frontend checks pass. The rebuilt
compiler's embedded legacy linker produces an ENCL image identical to the
accepted `9c26b140` image for `int64` return 42. All three compiler files are
8,939,888 bytes, 16 bytes above the preceding normal image. Retained third:
`96fc7ed1363c0cc96865d8f0568e8950451d0f6ba467b051845bca2f6c579e81`.

The SDK changed during this step. Its final external-source guard caught three
changed files; the ENCL format document remained identical. The original
comparison and drift check remain in the primary archive. A fresh snapshot at
SDK commit `bd1a89a5` confirms the canonical format, architecture, page-size and
ABI values, and all six complete images still match. Snapshot hashes close
against the original SDK files. The optional `ENNUI_SDK` helper in the existing
runner passes using these same outputs on both backends, with no extra builds.
Future SDK changes should trigger a fresh comparison, not an unqualified claim
against a moving checkout.

Complete initial tests, SDK comparison, bounds, CLI and self-host evidence:
`ba65b02f2aea2eb051b6ecc5084c6d1847e27ac4ca6abdad7ad3f818263b1c00`.
Current SDK snapshot, six reference images, drift/closing checks, permanent
helper results and final source snapshots:
`fd87f64ed8381ce8948927d5544b70436372847be99c1b28879447fe31abcacf`.
Both archives were independently extracted by per-file size/SHA, full stream
consumption and closing originals. Six completed caches were retired only after
the primary archive verification. Work-folder usage remains below 3 GB.
