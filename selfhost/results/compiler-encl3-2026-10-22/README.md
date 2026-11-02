# Compiler ENCL revision 3

This completes the requested minimal Ennui diversion after linker checkpoint
`c68d7818`: installation/package `mld`, compiler POOKA output, SDK-defined ENCL
revision 3 and a minimal programme returning `int64`. Startup, ABI and memory
handling remain separate work. No kernel/hardware execution is claimed.

Ennui builds default to `--format encl3`; explicit `--format encl` keeps legacy
v1/v2 output and `--format pooka` emits the relocatable object. `none/arm64`
retains its existing legacy writer. The compiler derives the mandatory build
identity as hexadecimal SHA-256 of its POOKA object through an existing internal
hash helper. Linking and conversion are internal; LLVM supplies the temporary
instruction object through `opt` and `llc`. Native architecture modules and
elimination of those last external tools remain future work.

New POOKA/revision 3 conversion places read-only constants in CODE, raises valid
small alignments to four and pads only the section tail. Original symbol offsets
are retained. The explicit legacy path retains its existing constant placement.
Unsigned sizes, symbol values and signed addends keep their full format ranges.
Executable BSS and invalid source alignment are rejected before normalisation.
Freestanding outputs are uncached; hosted lowering and backend revision 22 are
unchanged. Existing minimum-ABI 2 metadata is retained, without adding an ABI.

| Verification | Result |
| --- | --- |
| Actual adapter, direct and LLVM | Full existing family plus read-only padding/legacy-placement and executable-BSS controls pass; zero leaks |
| Default and explicit revision 3 | Return 42 and `0x1122334455667788` match independent SDK and `mld` images exactly |
| Cortex-A76 immediate programmes | 244-byte revision 3 images; explicit legacy remains 160 bytes |
| Embedded constant | Volatile load retains the five-byte read-only asset in CODE; complete 252-byte image matches the SDK |
| Generic CPU | Wide return verifies with independently evaluated instructions and balanced frame; 176-byte image |
| Output/error controls | Existing POOKA and ENCL preserved; wrong target/runtime and unsupported debug information rejected |
| Static self-host | Three fresh normal generations at one cache pathname; second/third whole-image fixpoint and frontend pass |
| Rebuilt compiler outputs | Immediate and constant revision 3 match SDK; explicit Ennui legacy and none/arm64 legacy match accepted original images |
| Existing freestanding ELF family | Pass |

No runner is added. New rows reuse the compiler's existing adapter/ENCL family,
assembler reference and independent evaluator. The public POOKA linker/limit
families were already verified at `c68d7818`; unchanged families are not repeated.

The first new adapter run caught an actual normalisation bug: invalid alignment
three was raised to four before validation. The existing malformed-field row
failed. Validating source alignment first fixes it; the compiler was rebuilt
before acceptance and both backends pass the complete family. The original
unpromoted producer, fixture, output and failure are retained.
The generic CPU control then exposed a verifier assumption: its scheduler puts
a constant move between stack allocation and frame-pointer setup. The evaluator
now checks instruction effects and a balanced frame through RET, allowing that
valid order. All previously passing images were rechecked, and remaining
negative controls ran without repeating their adapter/compiler/tool builds.
No failing candidate was committed.

The corrected normal static compiler is 8,956,512 bytes in all three generations,
16,624 bytes above the preceding 8,939,888-byte compiler. This is a feature cost;
no compiler-throughput, heap, programme-RAM or performance benefit is claimed.
Retained normal third SHA-256:
`ddf1f4b116ec1144ff1ea1bcfe83d9411cee69c7aab77f9adec12a6e494efabe`.

The SDK was copied read only with closing original guards before use. Its
canonical JSON confirms format 3, AArch64 1, page bytes 4096 and data ABI 2;
`sdk-inputs.tsv` pins the snapshot used by independent comparisons. The SDK may
continue to change externally; results refer to this pinned source, not a moving
checkout. Tests wrote only into owned temporary/evidence folders.

Durable example artefacts are under
`.bench-work/evidence/compiler-encl3/compiler/examples/`:
`entry-pooka.pook`, `entry-encl3.encl`, explicit legacy `entry-encl.encl`,
`none.encl`, and the constant programme's object/image/source. Root and installed
compiler binaries were not replaced. An unrelated untracked `tools/mld/mld`
binary was preserved.

The original ordinary-build reserve check used standalone arithmetic under
Apple Bash and did not stop when its 300 MB reserve was unavailable. Subsequent
controllers use explicit failure exits. Based on prior serial self-host cohorts
well below 100 MB of added working storage, the corrected cohort reserved
200 MB; small semantic builds reserved 125 MB. The user's absolute 3 GB ceiling
was retained throughout, including a bounded streaming archive write. This is a
controller-policy adjustment, not a compiler measurement.

Next: return to fresh profiling before selecting another optimisation. Keep the
existing amd64 ideas in the architecture/performance plans; this format work
makes no amd64 performance claim. The unused freestanding memory helper remains
a known size opportunity, requiring a proof that backend-generated calls still
resolve before any removal.

Complete raw evidence archive SHA-256:
`b669644aaa4d056beb995baf54eb8dd2961db985394f46d6511092f7d851456c`.
Every payload was independently extracted and checked by size/SHA, full stream
consumption and closing original before six completed caches were retired.
Source, images, examples and all failures remain; restore caches/retired paths
before historical replay. Final working storage is approximately 2.78 GB.
