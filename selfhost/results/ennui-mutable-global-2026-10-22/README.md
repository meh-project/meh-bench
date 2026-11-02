# Freestanding mutable globals

The kernel team's ENCL revision 3 reproducer failed before linking with
`unsupported AArch64 ELF relocation 311` (`R_AARCH64_ADR_GOT_PAGE`). LLVM IR
left the defined mutable global interposable, so static relocation mode alone
still generated a GOT access. The freestanding image has no dynamic symbol
interposition or GOT resolver.

Mutable global definitions now carry `dso_local` in freestanding IR, including
scalar, default, string and list definitions through one shared storage helper.
The existing direct page/low-offset relocation families handle these references;
no GOT emulation or loader text patching is introduced. Hosted definitions retain
their previous linkage. The LLVM backend cache revision increases to 2; the
Darwin ARM64 revision remains 22.

| Verification | Result |
| --- | --- |
| Original report, Cortex-A76, runtime none, explicit entry | Previously failed; now builds a 288-byte ENCL v3 image |
| Existing compiler POOKA/ENCL family | Pass, including direct/LLVM adapter checks with zero leaks, legacy output, generic CPU and error controls |
| New mutable DATA/BSS fixture | 332-byte image; independently decoded addresses hold at image bases 0 and `0x12345000`; no loader fixup chunk |
| Independent SDK linker | Complete mutable image matches byte for byte |
| Existing freestanding ELF family | Pass |
| Existing hosted globals fixture | Direct and LLVM execution produce `module globals ok`, with empty stderr |
| Static self-host | Three fresh generations at a fixed cache pathname; second/third normalised content identical |

No kernel execution is claimed. The new fixture extends the existing runner and
independent verifier; it covers initialised DATA and a zero-filled BSS store.
The SDK source/JSON snapshot and closing source identities are recorded in the
raw evidence. Normal static compiler size is 8,956,544 bytes (32 bytes above the
preceding feature compiler). No performance or memory benefit is claimed.

The original report was removed from the repository root after all checks passed.
The evidence archive retains the reproduction, before/after logs, source and
compiler identities, SDK snapshot, three compiler generations and verification
logs. `payload.sha256` records its regular files. Working artefacts are retained
under `.bench-work/evidence/ennui-mutable-global`; no installed compiler changed.
