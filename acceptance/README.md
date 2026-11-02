# Acceptance runners

`run-direct.sh` and `run-llvm.sh` run small, named acceptance groups from
their respective TSV manifests. They filter by platform and architecture,
support selecting a test or restarting from an ID, and can record successful
IDs in a fingerprinted checkpoint file.

The current manifests are a pilot, not a completeness claim. The direct
manifest includes grouped interface, channel, qualified, list, string, scalar,
struct, map, buffer, set, sync, free-built-ins and variadic-call tests. It also
runs the targeted `select_channels` stress and ownership check. The LLVM
manifest includes the variadic-call group as a focused shared-analyser
regression. The LLVM manifest also checks external-runtime interface
deallocation. Both manifests run the managed variadic fixture with leak
reporting; its LLVM row is a focused ownership regression. The LLVM manifest
also runs managed tuple-map and tuple-channel regressions in normal and ASan
modes, plus focused cancellation-ownership checks for coroutine frames and
channel cleanup on LLVM. The direct manifest also runs the raw string-slot
toolchain check, which compares both backends
and verifies the direct assembler path, plus compares direct and LLVM for calls
with 9 and 17 arguments. It also runs the focused dynamic loop-defer regression
on both backends. Add a group only after its intended checks pass on the backend
in that row. Rejection fixtures and ABI or linker checks should remain
independent units so the runner can verify their expected failures and external
boundaries explicitly.

`meh-test` rows are functional groups: the compiler builds and runs the Meh
program, whose assertions and exit status report failures. `meh-reject` rows are
adversarial compile tests: the fixture must fail promptly with the recorded
source-labelled diagnostic and must not leave an executable. Keep these rows
separate so a failure can be selected or resumed independently. The manifests
contain only this repository's compiler, runtime, standard library and fixtures;
they do not invoke third-party project test suites.

Run `./acceptance/run-direct.sh --list` or
`./acceptance/run-llvm.sh --list` to see the selected host coverage. The
direct runner is intended for Darwin/arm64; LLVM can later gain explicit
cross-target rows when those checks are useful on this host.
