# SP-relative register-argument loads

The source-`cbdee12d` compiler plus the retained `source.patch` loads register
arguments directly from their temporary stack pack using the existing bounded
stack-word helper. It avoids deriving an SP alias solely to load a register.
Stack-passed arguments and genuine address escapes retain their existing
handling. This makes eligible numeric homes allocatable across C calls without
relaxing the allocator's escape guard. Artefact caches already include the
active compiler's bytes, so this emitter change invalidates affected entries.

One M1 Max / Darwin arm64 host, balanced policy, full static runtime and static
standard library. Baseline-direct uses the preserved source-`63791ace` compiler
with `stack`; darwin-arm64 uses the newly built compiler with `neon`, including
numeric allocation. LLVM uses the new compiler's normal LLVM path. Compilation
and validation finished before ordinary timings began. Seven rotated samples
of five checked executions per cell retain every observation:

| Workload | Old stack (ms) | New allocation/NEON (ms) | LLVM (ms) |
| --- | ---: | ---: | ---: |
| hot_loop | 98 | 98 | 126 |
| float_math | 70 | 70 | 96 |
| string_scan | 26 | 26 | 28 |
| interface_dispatch | 68 | 68 | 164 |
| numeric_arrays | 92 | 92 | 92 |
| numeric_maps | 212 | 4 | 212 |
| numeric_calls | 240 | 170 | 158 |
| parse_records | 34 | 34 | 200 |
| syntax_tool | 84 | 84 | 158 |

`numeric_calls` improves by **29.2%** (1.41×); its median peak RSS is unchanged
at 2,277,376 bytes and both direct executables are 119,296 bytes. This measures
the combined effect of simpler argument loading and newly enabled allocation,
not their separate contributions. The earlier
[allocation-only control](../numeric-calls-2026-10-17/README.md) had stack and
locals both at 240 ms because the SP aliases prevented allocation.

The numeric-map improvement is the previously established vector path, not a
new benefit of this argument-load change. All other direct medians are flat;
there is no regression above 5% in this seven-sample set and no general memory
gain. Runtime medians do not establish compiler compilation cost improvements.

The newly built compiler checked its full source corpus, then passed allocation
and policy checks, C tuple/record ABI, C interface ABI, nested C records,
dynamic-library arguments, record/interface library interoperability and NEON
tests. The strengthened allocation test verifies preserved FP and GPR saves
and restores in executed loops/pressure functions across `fabs` and `llabs`.
Its initial failed assertion used a Mach-O symbol range that stopped before a
loop's epilogue; full-function extraction corrected that test. `driver-v1` and
the failed test artefacts remain in the temporary verification directory.
NEON logs include two expected short-source bounds aborts, followed by the
explicit passing result. No protection checks were suppressed.

`timings.tsv`, `medians.tsv`, build/validation tables, source and binary hashes,
test logs and raw numeric-call resource records preserve the evidence. Full
raw batches remain under `/tmp/meh-codegen-overhaul/c-call-load-verification`.
Current-source bootstrap/fixpoint and broader protection checks remain separate
acceptance work; the targeted tests do not substitute for them.
