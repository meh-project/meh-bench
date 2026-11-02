# Refresh CPU attribution after decoded register discovery

The next strongest bounded lead is existing borrowed-signature membership:
`arm64CollectionParametersBorrowed` accounts for **13.62% inclusive root CPU**
while linearly searching signatures by object identity. Its own loop accounts
for 4.85%; reference management and iteration contribute to its inclusive cost.
This is an investigation target, not a measured speed-up or permission to change
ownership semantics. Main compiler sources remain unchanged by this checkpoint.

## Recording and validation

Reused the verified unstripped main producer from the register-field promotion:
SHA-256 `f3eae3e7f44bf43118f7981c4ca5f3a11f400564d5eda9f6761072a894013053`,
9,684,576 bytes. Recorded checkout `834eaa0e`. One unprofiled full build warmed
its dependency cache, then the same producer built the same compiler sources at
the same cache/output paths under Time Profiler 27.1. Both builds use generic
ARM64/neon, balanced optimisation, full static runtime/stdlib and one
worker/shard. No concurrent builds or benchmarks ran. No debug/profile-symbol
flags changed compiler optimisation policy.

A fresh C probe repeats the established four-second/two-second hot caller chains
and one-second idle control. Its independent recurrence checksum, expected
sample coverage and 64–69%/31–36% hot-chain attribution checks pass, with no
idle/unused-function CPU charged. The existing streaming XML reader and controls
were hash-validated before reuse. The consolidated reference/recursion/filter/
weight/missing-stack control and nine malformed input rows pass; no permanent
test entrypoint was added. The caller reader only extends the selected function
names; stack parsing and weighting remain unchanged.

The launched compiler exits zero, with a 57.010-second profiled process lifetime.
Analysis selects only root PID 92209 and Running samples in the unique CPU table;
external assembler/linker CPU is excluded. There are **45,627 samples / 45.627
seconds CPU weight**, including 37 ms unavailable backtraces (0.0811%) retained
in the denominator. Inclusive percentages overlap and must not be summed.

The warm and profiled compiler images are byte-identical, SHA-256
`e86e620a8b31bd338a9d08eaeaed5a36f7a85f70ade2fd96fea956634626da94`.
The output passes the existing frontend reachability fixture. Closing checks of
all recorded compiler/stdlib/script sources, producer, driver, reader/control
inputs, checkout revision and worktree status pass. Streaming analysis takes
31.68 seconds and 103,612,416 bytes maximum RSS; those are analysis-tool costs,
not compiler RAM measurements.

## Attribution

| Function | Inclusive root CPU |
| --- | ---: |
| `arm64CollectionParametersBorrowed` | 13.62% |
| `arm64ExprType` | 13.43% |
| `arm64AllocateDecodedLocalHomes` | 9.12% |
| `arm64DeclaredType` | 4.80% |
| `strings.HasPrefix` | 3.69% |
| `strings.IndexOf` | 2.97% |
| `arm64LocalUsedRegisters` | 1.69% |
| `arm64ClassFieldOffset` | 0.50% |

Selected direct caller relationships include Contains → IndexOf (2.97%),
variadic-signature checking → Contains (0.99%), frame sizing → HasPrefix (0.92%)
and local-home safety → HasPrefix (0.87%). Remaining prefix/search byte copies
are plausible secondary leads. Field-offset caching remains lower priority.
Necessary retain/release operations must not be removed merely because they are
hot. Full self/inclusive/caller tables and coverage counts accompany this report.

The previous CPU profile used fresh dependency caches and predates three
improvements. Its percentages have a different denominator and input revision;
percentage differences are not additional throughput or RAM gains. The existing
seven alternating build pairs remain the register-field speed evidence.

## Audit the next bounded experiment

`borrowCollectionParameters` is private to `Arm64State`. Source search finds one
constructor initialisation, three registration sites and one membership scan:

- Named interface methods registered during state preparation.
- Newly synthesised function-interface `invoke` signatures registered on demand.
- Class-method wrapper signatures registered during wrapper preparation.

Membership currently compares `FnSig` object identity, not names, parameter
contents or signature equivalence. Registrations only append; no deletion,
replacement or index-based reads exist. All three consumers (class, collection
and record parameter handling) share the same membership predicate. This makes
an identity index a better candidate than a mutable type/layout cache.

A bounded candidate can replace the private list with `map[uint64]FnSig`, keyed
by `rawAddr(sig)` through a small unsafe identity helper, following the existing
node-identity helpers. Retaining each signature as the map value preserves the
owner reference and prevents address reuse while registered. Do not retain only
raw addresses. Lookup should compare the retrieved object with the requested
signature, preserving identity; missing and nil cases require explicit tests.
Convert every registration site together, including on-demand interfaces. No
public `FnSig` field, runtime ABI, ownership-effect summary or negative cache is
needed. This is a proposal, not implemented or validated candidate code.

First extend an existing appropriate fixture or use a temporary oracle against
the actual old scan, covering absent/nil identities, distinct signatures with
identical contents, repeated registration, signature mutation and registrations
after initial lookup. Then require output equality, three-generation self-host
and affected ownership/lifecycle checks before ordinary predecessor pairs.
Retain only if measured build, memory and size results justify it.

For future amd64, compiler-private identity membership and redundant collection
iteration removal are reusable ideas. Preserve that backend's own calling and
ownership rules; no amd64 performance result is established here.

## Retention

Raw recordings, XML, exact driver/controls/input identities, warm/profile output
identity checks and generated compiler remain in the ignored work folder. The
archive contains **412 payload files**, independently extracted and checked
against every original, SHA-256
`cb729bb3e817652c435ad9f2dbdc3666060216405c0af2d2842524978855d347`.
Only the completed dependency cache, byte-identical warm-output copy and
verification extraction were removed after successful verification. Unique
unstripped producers remain available. This is local retention, not an off-host
backup; the work folder remains below 3 GB.

The later prefix experiment independently extracted and verified `compiler.xml`
against this unchanged archive and its original payload hash before removing the
28,661,464-byte uncompressed export. Native recordings, analysis tables, useful
unstripped producers and the complete archive remain. Restore that member before
rerunning the original reader/input manifests; the
[retention record](../strings-prefix-no-copy-2026-10-21/register-profile-export-retention.tsv)
identifies its exact bytes.
