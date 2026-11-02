# Resolve the compiler comparison's runtime identity failure

The [stopped baseline comparison](../../../darwin-arm64/performance/results/cpu-decode-2026-10-19/README.md)
failed because its two builders selected different runtime dependency keys.
Their generated wrapper filenames ended in
`runtime-static/f1fdf2f7/meh_runtime_static.meh` and
`runtime-static/cef032d8/meh_runtime_static.meh`, under the same physical cache
root. Build flags participate in this key; sharing the cache root alone does
not guarantee identical diagnostic filenames across builder generations.

The primary objects have identical lengths. Exactly six bytes differ, all in
those keys in one complete NUL-terminated filename inside `__TEXT,__cstring`.
`byte-differences.tsv` records their zero-based file offsets and hexadecimal
values. Replacing only that filename's eight-character key with eight zeroes
makes the entire objects byte-identical. Members 2–10 were already identical.
The retained raw and normalised manifests cover all ten members in order.
The original builder hashes were revalidated; their incomplete historical
source provenance remains as documented in the stopped comparison.

The comparison harness now retains both manifests. Cross-builder equality
normalises only that exact generated filename in a Mach-O C-string section.
All other bytes remain significant. The primary member must contain the
expected source filename; malformed objects, missing paths and unexpected
archive counts fail. Each builder's warm runtime objects must additionally
match its own cold raw hashes, with no normalisation. Compiler-image equality
and semantic smoke checks retain their existing output-policy rules.

`tests/toolchain/runtime_object_identity_test.sh` exercises independent minimal
ARM64 Mach-O objects and complete two-member archives. It accepts the source
key change, rejects code and unrelated diagnostic changes, refuses suffix
matches inside another filename, leaves paths outside C-string sections
untouched, and rejects malformed objects, incorrect expected paths and extra
archives. It passes with the host Bash 3.2; the existing self-host gate tests
also pass. `tools.sha256` identifies the measured-comparison helpers.

This resolves the identity check without modifying compiler output or runtime
sources. It does not turn the two earlier cold observations into a completed
timing cohort. Seven alternating warm build pairs and separate memory/phase
profiling still require fresh runs on unchanged current inputs. No compiler
speed improvement is claimed by this harness change.
