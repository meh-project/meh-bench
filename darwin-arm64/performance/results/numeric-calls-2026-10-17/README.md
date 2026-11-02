# Numeric values across C calls

One preserved compiler with source `63791ace`, M1 Max / Darwin arm64,
balanced optimisation, full static runtime and static standard library.
The baseline-direct selector is `stack`; darwin-arm64 selects `locals`;
LLVM uses its normal pipeline. Seven rotated samples of five executions
check exact stdout, empty stderr and zero status on every execution.

| Pipeline | Median wall/run (ms) | Median user/run (ms) | Peak RSS median (bytes) |
| --- | ---: | ---: | ---: |
| Stack | 240 | 236 | 2,277,376 |
| Numeric allocation | 240 | 236 | 2,277,376 |
| LLVM | 160 | 156 | 2,277,376 |

No allocation speedup is established. Disassembly shows two `mov x9, sp`
sequences used solely to load C arguments from temporary stack packs. The
allocator's conservative stack-address escape guard rejects the whole
`numericCallLoop` function, leaving its numeric homes in the 512-byte frame.
This case therefore exposes a calling-convention limitation rather than
measuring successful numeric allocation. Preserve it when testing a fix.
The locals and NEON application objects are byte-identical, recorded in
`scalar-selector-objects.sha256`. LLVM may replace libc calls with intrinsics.

`timings.tsv`, `medians.tsv`, raw batch resource logs, initial validation
outputs and hashes retain the evidence. Source arithmetic and the exact
expected result are documented in the [benchmark guide](../../README.md).
These are generated-program timings, separate from compiler build costs.
