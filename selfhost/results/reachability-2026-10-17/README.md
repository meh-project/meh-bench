# Dependency-sensitive native reachability

Ordinary function bodies and class/function registries are fixed during native
reachability. Adding an interface table can expose dispatch targets, but cannot
change an ordinary body's direct calls or destructor graph. The compiler now
records whether a body queries interface dispatch tables. Previously scanned
bodies without that dependency need no repeat scan when unrelated tables grow.
Named function values, indirect calls and interface member calls retain
generation invalidation; field callbacks recurse through the indirect-call
path. Newly reached functions are always visited. Interface conversion scanning
is unchanged, and the growing global initialiser is always revisited.

The isolated prototype copied the C-argument-load sources and changed only
`arm64_backend.meh`. Baseline is the preserved compiler retained at `d235d2bd`;
prototype includes this reachability change. Compiler hashes and source
manifests retain their identities. Both built the same fixed C-argument-load
compiler input tree, before this cache change, with balanced NEON, full static
runtime/standard library flags, and
`MEH_BACKEND_OBJECT_ONLY=1`, on M1 Max / Darwin arm64. The two compiler objects
are **byte-identical**, SHA-256
`2eeaa9e01a6f0085f164f01360ae8f6fb56dc7bebe306554daab94c63a92d708`.

## Separate whole-compiler diagnostics

One instrumented build per compiler, not a repeated timing distribution:

| Observation | Baseline | Prototype |
| --- | ---: | ---: |
| Object-build wall time (s) | 163.01 | 99.84 |
| Reachability phase (s) | 81.059 | 18.078 |
| Reachability passes | 23 | 23 |
| Function scans | 22,861 | 4,254 |
| Interface conversion scans | 4,135 | 4,135 |
| Direct emission phase (s) | 65.705 | 65.732 |
| Assembler phase (s) | 7.357 | 7.326 |
| Peak RSS (bytes) | 898,744,320 | 898,990,080 |

Scans fall by 81.4%, while conversions and output remain unchanged. The observed
wall-time reduction is 38.8%; do not present it as a confirmed median or as
complete linking/self-build time. These preserved compiler binaries also come
from different codegen generations: baseline was built before the C argument
load improvement, prototype after it. The timing comparison describes their
aggregate behaviour; the scan metrics and nearly unchanged emission locate the
large observed difference. The later
[complete builder comparison](../builders-2026-10-18/README.md) confirms seven
ordinary full-build pairs on current sources: 166.88 / 103.92 s medians, matching
compiler content and effectively unchanged memory. The diagnostic pair above
retains its original input and instrumentation context.

## Ordinary tool object builds

Each tool had one separately traced preparation per compiler, then seven
alternating ordinary pairs. Every preparation and measured object matched its
first baseline object byte for byte. No other builds or profiling overlapped.
Final source and compiler hashes matched their initial manifests.

| Tool | Baseline median (s) | Prototype median (s) |
| --- | ---: | ---: |
| mehshape | 4.75 | 4.72 |
| meh-tools | 2.86 | 2.84 |
| countmeh | 2.76 | 2.73 |

These smaller graphs are effectively flat, with no regression above 5% in this
set. They measure object generation, not execution of the tools or full linking.
`tools/timings.tsv`, `tools/medians.tsv`, raw resource logs, preparations and
hashes retain all 42 ordinary builds and six preparations. The commands use the
same flags as above, replacing the input with each `tools/TOOL` directory.

The prototype checked its complete source corpus and passed a new late-dispatch,
function-value, global-initialiser and destructor fixture plus existing record
function-value and mixed-ownership fixtures on baseline, prototype and LLVM:
nine exact-output executions with zero reported leaks. The repository's focused
Darwin/LLVM reachability test also passed after promotion of the identical
source. Broader acceptance results are recorded below.

## Current-source native fixpoint

At `a35948b8`, three full native generations built the retained source with
balanced NEON, full static runtime/stdlib and one fixed runtime-cache path.
Each resulting compiler checked the focused reachability fixture. The second
and third have identical content under the existing Mach-O UUID/signature
normalisation; `fixpoint/normalised-hashes.tsv` records the hashes. Initial and
final source manifests matched. Generation resource logs and output identities
are retained under `fixpoint/`.

These are correctness-generation observations, not seven ordinary warm timing
samples. Each changed builder identity rebuilt the runtime dependency despite
the shared path, so their resource figures should not be compared directly
with earlier warm self-build medians. Frozen-bootstrap compatibility remains
a separate check.

## Protection and isolated installation

The unchanged current compiler passed the coroutine context ABI guard, static
runtime pipeline/cache test and debug information test, including LLDB source
breakpoints, imported-file backtraces, warm-cache dSYM regeneration and LLVM
output parity. The ABI guard was corrected at `2943e0dc` to recognise the
existing GOT-based Linux TLS accessors; no runtime code changed. This is static
Linux assembly coverage, not a Linux execution test.

A detached temporary checkout at `2943e0dc` built and installed the compiler,
mehshape, meh-tools and matching shared runtime/standard-library images into an
isolated prefix. The installed compiler passed `doctor`. Nothing was installed
into the user's toolchain, and frozen bootstrap sources, versions and tags
were unchanged.

With that matching installation, the existing ASan test passed: safe native
`memcpy` output matched and both backends detected the intercepted heap overflow.
The TSan test passed eight protected controls on direct and LLVM, detected all
sixteen races and confirmed that an ordinary direct build was unsanitised.
Compiler and library identity checks passed. Logs and source/toolchain hashes
are retained under [`protection/`](protection/).

The initial standalone ASan attempt failed before compilation because its
compatible shared libraries were absent. Its original log is retained as
`standalone-asan-missing-libraries.log`. Building the isolated installation
resolved that dependency failure; no sanitiser protection was disabled.
