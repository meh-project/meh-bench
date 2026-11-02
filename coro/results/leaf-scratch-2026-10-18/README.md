# Reject caller-saved local allocation without matching forwarding policy

This private compiler experiment is not integrated. Production code generation
remains unchanged. Against source revision `3729bbe3`, the experiment allows
otherwise-unused caller-saved GPR/SIMD registers for eligible call-free scalar
functions, retaining preserved registers as overflow storage. Whole-body
instruction checks reject calls and unknown effects; overlapping register views
are excluded. Frame rebuilding omits saves for the volatile allocation bank.

The existing allocator unit grid, with updated leaf-bank expectations, passes
on native and LLVM. Additional cases check call and unknown-instruction
fallbacks and overlapping GPR/SIMD views. Thirty-two registered/numerical
worker/family smokes pass with zero managed leaks. These focused checks do not
establish a full protection or bootstrap gate for the rejected compiler.

## Coroutine measurements

One preserved baseline compiler and the private candidate build identical
registered fanout/spawnwarm and four-task numerical sources with balanced NEON
and full static runtime/stdlib. Dynamic workers are 1/2/4/10. Eleven alternating
pairs over 32 cells yield 704 ordinary executions. Four integer cells then
receive fifteen alternating confirmation pairs (120 executions). Completion,
stderr, protocol and program hashes are checked. Preparation, profiling and
compiler builds do not overlap ordinary timing.

Confirmed integer-kernel medians, milliseconds; process peak RSS medians, KiB:

Workers | Baseline ms | Candidate ms | Change | Baseline RSS | Candidate RSS
---: | ---: | ---: | ---: | ---: | ---:
1 | 69.844 | 89.251 | +27.8% | 1,760 | 1,728
2 | 52.864 | 67.778 | +28.2% | 1,792 | 1,776
4 | 52.830 | 67.638 | +28.0% | 1,824 | 1,808
10 | 52.870 | 67.593 | +27.8% | 1,952 | 1,936

The pilot also regresses every integer cell by 27–28%; float64 medians remain
within 0.7%. Registered results are mixed and include unresolved regressions
above 5%. They are not promoted as scheduler gains, nor are additional
registered-cell confirmations needed to reject a policy that clearly fails the
integer acceptance workload. Full distributions retain median/p95, paired ratios
and median/maximum RSS; nearest-rank p95 is the maximum at these sample counts.

The emitted integer function's frame falls from 256 to 224 bytes and its entry
reserve from 1,024 to 992 bytes. However, the forwarding pass recognises
preserved scalar registers as alternate value sources. Replacing them with
caller-saved homes loses an alternate source, adding a load inside the parallel
assignment loop. The excerpts retain this concrete interaction. The smaller
frame and fewer saves therefore do not establish faster execution. Future
allocation work must account for the downstream forwarding policy and use
runtime evidence; this result does not reject all uses of caller-saved homes.

## General workload check

Seven rotating batches of five executions for each fixture/backend validate
945 further executions. All expected outputs match and stderr is empty.
Median milliseconds per execution:

Fixture | Baseline | Candidate | LLVM
--- | ---: | ---: | ---:
Integer loop | 98 | 98 | 128
Floating-point arithmetic | 58 | 60 | 96
String scanning | 26 | 26 | 28
Interface calls | 68 | 68 | 164
Numeric arrays | 92 | 92 | 92
Numeric maps | 4 | 4 | 214
Mixed numeric/C calls | 116 | 116 | 160
Record parsing | 34 | 34 | 202
Formatter round trips | 84 | 84 | 158

There is no general runtime gain at the harness's resolution. Raw external
timings have 10 ms resolution, or 2 ms per execution after batching. Native
batch peak RSS medians are 2,048 KiB throughout. Bash's own peak can exceed the
children's, so this does not establish unchanged per-workload allocation.
`general-summary.tsv` also records executable sizes. These are current matched
sources, not a comparison with historical LLVM or native binaries. The full
experiment has 1,769 validated ordinary executions; the candidate is rejected
and performance work moves to the separate TODO correctness follow-up.

The archive retains exact source patch, compiler/program hashes, build logs,
units, smokes, disassembly, raw samples and summaries. The initial unit expected
an occupied register; correcting that assertion to the first unused register
passes on both backends. An initial compiler build predates recognition of the
internal epilogue marker and is excluded from performance measurements. The
measured compiler was rebuilt after that proof correction, with matching input
hashes before/after. Binaries, caches and full library/source copies are omitted.
