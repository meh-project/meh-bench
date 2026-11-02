# Fresh CPU profile after declared-name memoisation

Profile main `caf93fb1` with the accepted symbol-bearing static normal-runtime,
balanced generic/neon producer, SHA-256
`0adf11098a1d3a3cb6d7d3c05d7700872647051178105d7faa5fb8979760eb09`.
Complete compiler/library/scripts content matches the validated checkpoint. The
workload is a full-runtime static compiler build with one worker/shard, a fresh
warmed dependency cache and a fixed output pathname. This is a CPU diagnostic;
the seven-pair throughput evidence remains in the accepted change's report.

Fresh native recurrence checksum, 2:1 hot-function and caller attribution,
idle/cold exclusion and ten reader controls pass. Warm and profiled outputs
match byte for byte; the resulting compiler passes its frontend check. Closing
source/tool/producer/revision/status guards pass. Coverage is 24,038 Running
samples / 24.038 seconds; missing backtraces account for 23 ms (0.096%).

| Inclusive CPU cost | Root sample weight |
| --- | ---: |
| Analyser | 20.74% |
| Expression type queries | 11.01% |
| Local allocation wrapper | 10.09% |
| Tokeniser | 8.89% |
| Stack-value forwarding | 8.19% |
| Function instruction facts | 5.08% |
| Frame-size analysis | 3.74% |
| Scanner byte matching | 3.53% |
| Variable cloning | 2.83% |
| Declared-type resolution | 0.12% |

Inclusive weights overlap and cannot be added or treated as predicted savings.
The prior profile assigned 4.89% to declared-type resolution; its registry-search
helper now accounts for 0.0083%. This supports the mechanism of the measured
change, rather than establishing another throughput result. Retain/release,
string concatenation and raw allocation/free dominate self samples. Heap bytes
and allocation counts remain unmeasured.

The next bounded experiment is scanner matching: retain the source list and
starting position in local variables during the comparison loop, preserving
failure position and the successful `advance()` path. The matcher has 2.77% self
weight, so there is more concrete potential than the four duplicate empty-list
resets in scope cloning (all list construction totals only 1.01%). Reuse the
existing text-module test family with only missing boundary/failure-state rows;
no new permanent runner. Require direct/LLVM semantic parity and inspect emitted
code before a short alternating screen. Stop if it is small, noisy or complex.

Function-instruction lookup remains another lead: map lookup directly beneath it
accounts for 0.86% root weight, while its total 5.08% includes necessary decoding.
An ordered per-function representation would need consumers to share the same
text/frame identity, refresh changed operands and preserve unknown boundaries
and the existing 64-local/8,192-operation limits. Do not assume all decoding can
be removed. Expression-type caching still requires a mutation/invalidation proof.

Future amd64 can apply scanner snapshotting and shared instruction facts with
its own operand/frame proofs. No architecture module integration, public/runtime
ABI change or amd64 performance claim belongs to these experiments.

The complete archive passed independent extraction, per-file size/SHA, inventory
and closing-original checks (423 files). Only its completed dependency cache and
identical warm-output copy were retired. Older compiler trace/XML files were
first streamed and compared against the authenticated prior profile archive;
`prior-raw-retirement.txt` records their archive-only paths. Restore retired
paths before replaying historical manifests. Working benchmark storage remains
below 3,000,000,000 bytes; recording retains its initial 200 MB and per-export
60 MB reserve checks. Profiling adds no permanent tests.
