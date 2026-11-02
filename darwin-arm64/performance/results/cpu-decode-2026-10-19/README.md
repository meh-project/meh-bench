# CPU and decode baseline observations

Seven rotating samples of five executions passed for all thirteen workloads
under the preserved baseline direct compiler, candidate direct compiler and
candidate LLVM backend. Every recorded compiler, fixture, source and executable
hash was checked before reusing the prepared set. Input checkout:
`60286f9db2c7aa805ad3781c5229fd5163b81f1d`, clean. Generic CPU, balanced
optimisation, full static runtime and standard library, Apple M1 Max.

Compiler SHA-256 identities:

| Builder | SHA-256 |
| --- | --- |
| Baseline | `c4d917da11b2a399b4e3de5cf00aa2bd39b338acef60f6a20475dcc28026ccf8` |
| Candidate | `e35a74fa94e5f7385dac66c39aea462aed4553b43e5594a3ec9f7f9587d44d0f` |

Both report `v0.73.2-dirty`. Their original build logs and the candidate patch
are preserved, but complete contemporaneous compiler-source manifests are
unavailable. The prepared source manifest identifies the fixture-build checkout;
it must not be presented as proof of either builder's complete source identity.

`runtime-summary.tsv` reports every workload separately. Median paired changes
are between -0.36% and +0.63%, except `width_branches` at -1.21%, with all seven
pairs faster. These are observations, not confirmed improvements or regressions:
fifteen-pair confirmation and extensions of small comparisons remain outstanding.

The complete-build comparison stopped during cold preparation. Baseline and
candidate produced 11,700,432-byte compilers in 117.60 and 108.40 seconds, with
peak RSS 973,144,064 and 972,554,240 bytes. These single cold observations are
not warm medians. Both passed their compiler-output checks. The runtime archive
comparison failed: dependency paths contain different cache identities, and the
first runtime object also differs in bytes. Members 2–10 have matching hashes.
The raw mismatch is retained; no validation was relaxed and no warm pairs ran.
The cause must be resolved before claiming a controlled builder comparison.

`static-summary.tsv` separates executable file size, the sum of loaded section
sizes (including BSS), BSS, and the largest explicit SP subtraction observed
in each disassembly. SP subtraction is an instruction-level observation, not
maximum call-stack usage; large frames can use several instructions. Batch
resource records are retained separately from compilation records. They do not
isolate programme RSS from the batch wrapper. No live-heap or allocation-volume
measurement is available. Prepared build phase traces are cold diagnostics;
separate compiler/process-tree profiling remains outstanding.

`evidence.tar.gz` contains manifests, fixtures, raw timing and validation logs,
disassemblies, section tables, phase diagnostics, runner copies and summary
scripts. It excludes executables and dependency caches. The earlier static
three-generation gate is preserved as prior correctness evidence, not a timing
sample for this checkout. No backend changes were made. Further optimisation
was deferred when the user redirected work to POOKA limits and code review.

The [runtime identity follow-up](../../../../selfhost/results/runtime-identity-2026-10-19/README.md)
now proves that the differing primary-object bytes are confined to the wrapper
filename's cache key. All ten members compare identically after that narrow
normalisation; the harness retains raw repeatability checks within each builder.
The stopped cohort remains incomplete and its measurements are unchanged.

The [completed confirmation](../cpu-decode-confirmation-2026-10-19/README.md)
uses a fresh prepared set on its separately recorded checkout. It completes the
builder pairs, longer runtime sampling and independent memory profiles without
pooling observations across the two input revisions.
