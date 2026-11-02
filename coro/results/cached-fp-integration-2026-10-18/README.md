# Integrate proven cached FP operations

The [experimental candidate](../cached-fp-2026-10-18/README.md) is now integrated
into the Darwin/arm64 backend. It admits counted-loop caches in small, call-free
numeric functions in coroutine-bearing programmes, reads cached FP operands
directly and updates cached compound destinations in place. Eligible functions
exclude addresses, managed values, calls, cleanup and suspension. Generated
register checks retain a fallback that regenerates the loop without caching.
Arithmetic order, ABI registers and existing literal materialisation remain.
The slower general-FMOV-immediate variant is excluded.

The original eleven-repeat comparison reduces the four-task ordered float64
kernel's median by about 57% against preserved-register forwarding, with matching
process peak RSS. LLVM remains roughly 7% faster. The separate
[seven-repeat, nine-workload comparison](../cached-fp-validation-2026-10-18/README.md)
finds a 17% general FP improvement and unchanged other medians at the harness's
resolution. These are numerical code-generation gains; registered spawn/fanout
and scheduler gains are not established by this change.

## Verification

The candidate passes these existing suites against the current standard library:

- Machine effects/forwarding and register allocation, native and LLVM units.
- Coroutine leaf allocation, all 32 worker/arena/pipeline configurations,
  including GPR/SIMD preservation, call fallbacks and frame/headroom checks.
- All 69 coroutine argument/FP/cancellation/reuse/stack/trace cases, zero leaks.
- NEON maps, dynamic-library arguments, C tuple/record calls and coroutine
  interface tuples.
- Debug source breakpoints, imported-file backtraces and warm-cache dSYM
  regeneration, with matching LLVM output.
- ASan safe execution and expected intercepted heap-overflow reports on both
  backends; all 17 UBSan backend/fixture checks, including required diagnostics.
- TSan protected controls on both backends, all sixteen intentional race
  reports, direct warm-cache instrumentation and an unsanitised ordinary build.
- Machine pipeline parity/frame checks, conservative none/debug policies and
  invalid-selector rejection; runtime cache sharing across native pipelines,
  separate optimisation-policy identities and selector/backend rejection.

The new numeric-loop test passes 80 configurations: legacy/stack/locals/NEON/
LLVM, four worker counts and ordinary/small arenas for two fixtures. It covers
zero-trip loops, break/continue, loop-local homes, casts, nested integer/FP
loops and five live FP values exceeding the four cached homes. Edge checks
include signed zero, subnormals, infinities, NaNs, self multiplication and
literal division by two. Non-NaN results match exact bits against a condition-loop
reference; NaNs compare as NaNs without a payload-equality requirement.
Object checks require actual in-place FP updates in locals and NEON modes.

New native/LLVM guard units reject incorrect cached destinations, unrelated
sources, overlapping SIMD writes, structured loads and calls. Both the isolated
checkout and repository-source unit commands pass. `tests.sha256` identifies
the new test inputs. `root-port-validation.log` verifies the port against the
experimental source manifest before removing one trailing blank line from the
new guard module; the repository fixpoint records the resulting source identity.

## Build and provenance

The private candidate's second and third native compiler generations match
after Mach-O UUID/signature normalisation. `private-fixpoint/` retains source
and stdlib guards, compiler hashes, checks and the normalised digest.

A fresh detached checkout under `/tmp` builds and installs the compiler,
`mehshape`, `meh-tools`, runtime and standard library to a new isolated prefix.
No installed user toolchain or frozen bootstrap generation is modified.
`install.log`, `install-doctor.log`, source guards and compiler/library hashes
record that build. Doctor resolves LLVM/LLD 23.1.3. Source identities match
before/after the checks; the installed compiler and library hashes also match.

Two setup failures are distinguished from compiler defects. The first ordinary
timing attempt lacked permission for macOS resource accounting; the completed
matrix is separately archived. The initial ASan invocation used the standalone
private compiler without compatible shared libraries. Its full failure is kept
in `checks/asan-without-shared-libraries.log`. Building the isolated matching
libraries resolves that dependency, and the unchanged ASan test then passes.
The detached checkout also needs the current ignored generated C headers;
the installation driver copies and verifies their recorded identities.

`complete-protection.sh` preserves the exact local setup and check commands.
Successful existing test scripts clean their temporary programmes; their suite
logs and assertions define the recorded coverage. These checks add Darwin/arm64
coverage, not Linux or additional SDK/OS execution coverage. Old/new compiler
execution timings and the registered coroutine rebaseline remain separate work.

The refreshed repository-source native fixpoint also passes. Its second and
third compilers match after normalisation, with SHA-256
`963864d7a5e7103fbca87a6fb512c37907f89dba235bc78504a173501e937950`.
`root-fixpoint/` retains the complete source guards, raw compiler hashes,
build logs, compiler versions and normalised digest. This check uses the integrated source
at the repository path, following the successful private-source check.
