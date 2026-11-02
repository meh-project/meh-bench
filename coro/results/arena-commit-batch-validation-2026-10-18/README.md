# Validate arena batching through an isolated installation

The arena batching implementation at `542fa972` now passes a fresh isolated
compiler/tool/runtime/stdlib installation and the existing protection suites.
This extends the [implementation checkpoint](../arena-commit-batch-2026-10-18/README.md);
it adds no new performance measurements.

The detached checkout builds `mehc`, `mehshape`, `meh-tools` and both shared
libraries into a new task-private prefix. `doctor` resolves the installed
stdlib/runtime and LLVM/LLD 23.1.3. The installed allocator source matches the
repository candidate. No user-installed toolchain, frozen bootstrap generation,
version/tag or release artifact is changed.

Passed checks:

- ASan safe execution and expected intercepted heap-overflow reports on native
  Darwin/arm64 and LLVM.
- All seventeen UBSan backend/fixture checks, including required overflow
  diagnostics and constant/dynamic negation IR checks.
- TSan protected controls on both backends, all sixteen intentional race
  reports, and the ordinary unsanitised direct build.
- TSan private-stack mapping, reuse, growth and race controls on both native
  and LLVM backends.
- Four additional executions of the extracted allocator differential harness:
  native/LLVM with ASan/UBSan. Each passes all 201,744 cases, matches ordinary
  output and reports zero managed leaks.

TSan deliberately disables arena stacks in the existing runtime, so its stack
checks do not directly exercise arena refill. The extracted ASan/UBSan test
covers the allocator code and real output/free-list buffers with mocked mapping
hooks; it does not establish OS behaviour after failed protection syscalls.
Real arena stress and native/LLVM stack-reserve checks remain recorded in the
implementation checkpoint. Linux execution is not added by this record.

Repository and checkout compiler/stdlib source hashes match before and after.
The installed compiler/library hashes also match after all protection tests;
ignored generated headers were copied and compared explicitly. `protection/`
retains original logs, guards and pass/completion markers. Expected abort and
race diagnostics remain required, rather than being suppressed. `unit-protection/`
contains build logs and complete output from the four additional unit runs.
Drivers retain original temporary paths. `SHA256SUMS` covers the published files.

The runtime-global collision reproducers in the preceding record remain an
open compiler correctness follow-up. These successful checks do not claim to
fix that separate issue or complete the broader performance programme.
