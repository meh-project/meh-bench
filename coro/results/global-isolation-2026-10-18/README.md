# Isolate programme and runtime global bindings

Source fix: `f683c2aa`. A programme global named `coroArenaLock` previously
replaced the runtime's type entry or produced duplicate LLVM globals. Both
minimal signed/unsigned reproducers failed on the preserved compiler; both now
build and print the expected value on native arm64 and LLVM.

The analyser gives colliding declarations module-qualified keys. When the
runtime prelude is loaded after programme declarations, the earlier programme
node moves to its own key and the runtime retains its existing ABI name. Global
reads, assignments, compound updates, callback queries and defer preflight use
the matching module key. Local bindings take precedence. Runtime locals ignore
unrelated programme/import globals. LLVM declaration emission follows the same
visibility and local-shadowing rules. Runtime layouts, exported ABI names,
versions and frozen generations are unchanged.

## Verification

The permanent `global_name_collision_test.sh` covers custom/default primary
modules, both declaration/import orders and an explicitly loaded runtime.
Signed, unsigned, float64, string and function-valued globals coexist with
runtime globals of the same names. It checks reads, stores, compound updates,
local parameter shadowing, deferred global reads, qualified imported globals,
direct/indirect callbacks, a coroutine callback and concurrent registered tasks.

All twelve ordinary configurations pass: three sources, native/LLVM and
shared/static linkage. Both linkage invocations additionally execute their LLVM
TSan build. Expected stdout and zero managed leaks are required. The shared
cases use the preceding verified runtime libraries, providing a compatibility
check across the compiler change. Existing module visibility/private-rejection,
global move/take/constant-rejection, default-list and struct-default suites pass.

The preserved frozen v1 compiler builds the fixed compiler; its binary hash
still matches the earlier verified seed. All 709 frozen-source manifest entries
match. A fresh native three-generation compiler fixpoint passes with unchanged
compiler/library source guards. Normalised second/third digest:
`a2bd18feaeee5c1fe2aeeb992ea7cb32338e410a4175c5ed592a7140bca2ecca`.

Seventeen UBSan checks pass. TSan protected controls pass on both backends,
sixteen intentional races remain reported, and ordinary output remains
unsanitised. LLVM and direct stack mapping/reuse/growth/race suites pass. A fresh
isolated compiler/tool/library installation, doctor and installed ASan controls
pass with matching source and toolchain guards. Runtime and standard-library
exported symbol sets match the preceding installation. The freshly installed
compiler also passes the shared collision regression, including LLVM TSan
execution. All execution evidence is Darwin/arm64; no new Linux execution or
performance improvement is claimed.

## Preserved failures and recovery

Expanded tests first exposed imported globals interfering with runtime locals,
then LLVM treating a boolean local as a string global. Both findings led to
the final visibility fix; their failure logs remain in the archive. Two new
fixture setup errors were corrected: a returning coroutine callback unsupported
by direct lowering, and an unterminated void function type before another
function declaration. The final test retains callback and coroutine coverage.

Two direct-v0 bootstrap attempts were the wrong verification route: v0 builds
frozen v1, which builds current sources. They failed on existing current-source
syntax. The proper preserved v1 gate passes. A temporary slice spelling change
was reverted; no compatibility workaround or frozen-source edit is retained.

`evidence.tar.gz` retains minimal failures, the exact fix patch and test sources,
compiler/input hashes, focused/protection logs, frozen guards, native fixpoint
and isolated-installation evidence. Binaries, caches and full source copies are
omitted. The root `handover.md` identifies preserved local executables and
directories for resumption. The broader performance goal remains paused at the
user's request, rather than complete.
