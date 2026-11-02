# Prefer relative ARM64 library paths

Direct Darwin/ARM64 executables now search beside the executable and in its sibling `lib` directory before absolute build-directory fallbacks. Previously the standard-library absolute path came first, so a copied executable could silently load its build tree's libraries. Static and sysroot policy conditions are preserved. The complete assembly's runtime requirement is computed once and reused after assembly.

This is the independent library-path fix from the experimental stdlib investigation, applied to main without its unfinished function imports, storage changes or shared-state split. The cache revision advances to v11 to avoid the v3–v10 identities used by experimental compilers.

A fresh static compiler built from main's `682e6d0e` sources plus the recorded two-file patch passes source/producer/revision guards. The regression test builds an ordinary declarative project with an absolute fallback pair, copies its executable into sibling-library and `bin`/`lib` layouts, then checks actual dyld load paths with loader overrides unset. Both relative layouts choose their own pair; the no-local-library control chooses the absolute fallback. Each library loads once. A static build has no Meh dylib dependencies, and input library/compiler hashes remain unchanged.

The first test attempt compared a whitespace-padded `wc` result as a string and falsely rejected the correct load path. That harness failure is preserved; trimming the count fixes the assertion. The corrected test passes all four controls. No compiler change was needed for that assertion error.

The original independent implementation passed three static self-host generations and six assembly-equivalence builds in the experimental worktree. Main revision `d32978d0` also passes three static self-host generations with fresh stage caches: the second and third executables have identical normalised content. Source, producer, revision and working-tree guards pass. The observed generation times were 101, 99 and 100 seconds; these are validation observations, not a controlled performance comparison. Broader experimental ABI/storage validation continues separately. No speed, RAM or executable-size benefit is claimed here. This does not complete the remaining stdlib duplication investigation.

Run the regression with `bash tests/toolchain/darwin_arm64_relative_library_paths_test.sh COMPILER STDLIB_SOURCE MATCHING_LIBRARY_DIRECTORY`. Optional `MEH_TEST_LOG_DIR` preserves text logs while successful temporary binaries are cleaned.
