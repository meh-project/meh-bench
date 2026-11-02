# Branch through Boolean conditions

This focused comparison uses the full-word zero-branch compiler (`67dfbd25`)
as `zero` and the subsequent condition-only Boolean lowering as `logic`.
Conditions now branch through parentheses, negation and short-circuit logical
operators without materialising an intermediate Boolean. Negated comparisons
and parity tests invert the appropriate conditional or bit-test branch.
Expression-valued Boolean results and conservative pipelines retain their
existing lowering.

All six binaries use identical current runtime and workload sources, balanced
optimisation, embedded providers, default arenas and dynamic workers. Every
build and correctness check finished before timing. Fifteen alternating pairs
ran the unchanged workload sizes at one and ten workers. The confirmation
medians are:

| Workload | Workers | Previous (ms) | Candidate (ms) |
| --- | ---: | ---: | ---: |
| fanout | 1 | 33.686 | 33.014 |
| spawnlocal | 1 | 79.528 | 78.365 |
| pingpong | 1 | 339.565 | 334.892 |
| fanout | 10 | 106.316 | 106.093 |
| spawnlocal | 10 | 91.634 | 90.413 |
| pingpong | 10 | 433.560 | 427.899 |

These are modest gains; this phase does **not** establish complete coroutine
recovery. Maximum RSS is essentially unchanged. The initial run again had a
slow first execution for each new candidate binary at one worker; all initial
observations and p95 values remain in [initial-samples.tsv](initial-samples.tsv)
and [initial-summary.tsv](initial-summary.tsv). The confirmation run did not
repeat those outliers. [samples.tsv](samples.tsv) and [summary.tsv](summary.tsv)
retain all confirmation observations, p95 and maximum peak RSS.

The current structured producer passes the native machine corpus, Apple and
LLVM assembler controls and linked C execution controls. The C controls test
short-circuit side effects on arbitrary non-zero Boolean words, signed and
unsigned negated comparisons at integer boundaries, and negated parity for
negative and high-bit inputs. Existing ownership and value-identity controls
pass. The rebuilt compiler also passes the pipeline runtime, frame-compaction,
conservative-policy and selector-rejection checks. Initial failed test logs
are retained: the new expected assembly included a zero memory displacement
that the formatter correctly omits. Corrected controls pass.

`CHECKOUT` denotes the repository root in [binaries.sha256](binaries.sha256).
[inputs.sha256](inputs.sha256) records compiler and changed-source identities;
[providers.sha256](providers.sha256) records embedded provider identities.
Build commands match the [preceding phase](../zero-branches/README.md), using
`logic-candidate-final`, `logic-cache` and `logic-WORKLOAD` for this candidate.
After all compilation finishes, reproduce paired timing with the retained
[measurement driver](../zero-branches/pair.rb):

```sh
ruby ../zero-branches/pair.rb "$CHECKOUT/.bench-work/coro-native-recovery" \
  zero logic FRESH_RESULTS
```

Retained build, validation and failure logs, executables and per-observation
stdout/stderr are under `.bench-work/coro-native-recovery/logic-*`.
