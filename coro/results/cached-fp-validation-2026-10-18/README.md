# Broader cached-FP validation

This record follows the [private FP experiments](../cached-fp-2026-10-18/README.md).
The initial candidate compiler is identical to that experiment's in-place
candidate. The preserved forwarding compiler provides both the native baseline
and LLVM output. Sources, flags and inputs match within the comparison. All
nine fixtures are copied from `bench/darwin-arm64/performance`; `syntax_tool`
executes the complete formatter parse/format/reparse path.

Seven rotating samples per fixture/backend each batch five executions, for 189
batches and 945 validated executions. Builds, preparation runs and subsequent
safety checks are outside timings. All outputs match their expected files;
all stderr is empty. Native runtime object hashes match, and source identities
match before/after preparation. Recorded binary hashes were rechecked when
archiving. The first timing attempt failed because the sandbox denied
`/usr/bin/time -l` access to `kern.clockrate`; it is excluded. The complete
matrix ran with the required permission.

Median elapsed time per execution, milliseconds:

| Fixture | Baseline | Candidate | LLVM |
| --- | ---: | ---: | ---: |
| Integer loop | 98 | 98 | 128 |
| Floating-point arithmetic | 72 | 60 | 98 |
| String scanning | 26 | 26 | 28 |
| Interface calls | 68 | 68 | 164 |
| Numeric arrays | 92 | 92 | 92 |
| Numeric maps | 4 | 4 | 214 |
| Mixed numeric/C calls | 116 | 116 | 160 |
| Record parsing | 34 | 34 | 202 |
| Formatter round trips | 84 | 84 | 158 |

The general FP workload improves by 16.7%; other medians are unchanged at the
harness's resolution. These results do not imply universal LLVM parity or a
whole-program compiler speedup. Raw `time` measurements have 10 ms resolution,
which becomes 2 ms per run after batching. The shortest fixture is particularly
coarse. No repeatable regression above 5% is established by this matrix.

`summary.tsv` reports memory in KiB and executable size in bytes. Median
externally accounted peak RSS is 2,048 KiB for every native batch. This is a
process batch launched through Bash, whose own peak can exceed the children's;
it does not establish a per-workload allocation improvement. The separate
coroutine experiment retains in-program process RSS as well as external RSS.

`samples.tsv` preserves raw batch-normalised timings; `raw-observations.txt`
retains resources and output validation. Scripts preserve the original local
commands and paths, not a portable one-command harness. Binary images and
caches remain outside Git. Safety and self-host evidence are recorded separately
as the remaining checks complete.
