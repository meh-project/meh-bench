# One bounded class-name lookup candidate, then Ennui diversion

The accepted profile assigns 4.43% inclusive CPU to `arm64ClassInfo`, including
1.56% map iteration. Audit its struct registry's complete lifecycle before edits:
initialisation, every write, map aliases passed to layout helpers, descriptor
mutations and all callers. An exact-name lookup must stay first.

If membership is stable after backend registration, enable a small bounded
fallback-result cache only at that point. A normally constructed test state keeps
it disabled and retains live-registry behaviour. Cache the original descriptor or
miss by the current name string; never cache mutable `SType` values, reorder a
suffix scan, change interface resolution or assume an unqualified name is unique.
At capacity, existing cached results may be used but new names must follow the
ordinary scan. Release storage with the backend state. No public/runtime ABI,
compact-field, floating-point or allocator-limit change is intended.

Reuse one table-driven oracle with actual predecessor/candidate helper bodies and
independent exact/qualified/missing expectations. Include ambiguous suffixes,
repeated queries, nil-result presence, descriptor identity, disabled-cache registry
updates and capacity fallback. Build the oracle on accepted direct and LLVM;
batch cases in each programme, without adding permanent entrypoints. Reuse the
existing class/field/closure semantic families where they cover distinct behaviour.

Verify three static generations and strict frozen-input output identity before
seven paired compiler builds. Reuse thirteen-workload baseline/LLVM data only
after source, fixture, image and archive identities prove it applicable. Any
generated-output change needs investigation and an appropriate cache revision;
do not accept changed resolution as an optimisation. Confirm regressions with
fifteen pairs, keep memory/sections/frames and lifecycle checks proportional to
the actual change, and commit verified progress promptly. Stop if correctness
needs repeated difficult fixes or the measured gain is not worthwhile.

After this candidate is retained or disqualified, switch to the user's diversion:

1. Include `mld` in `mehc install` and compiler packaging, verified with staged
   installation/package contents rather than overwriting the user's installation.
2. Support Ennui POOKA object output for the Ennui/Cortex-A76 combination.
3. Have `mld` produce ENCL binaries.
4. Compile a programme returning `int64` into a minimal Ennui ENCL executable.

Inspect the current linker, POOKA and ENCL specifications before implementation.
ABI and memory handling are being developed separately and are explicitly out of
scope. Keep generic ARM64 default, LLVM lower priority, WASM deferred and all
testing in the main thread. Record the corresponding future amd64 lookup idea;
do not claim an amd64 result.
