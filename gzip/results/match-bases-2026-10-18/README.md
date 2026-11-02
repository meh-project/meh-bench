# Skip unconditional matcher address hoisting

Not retained, following the user's request to skip modest large-input gains
with smaller-input losses. The public stdlib matchers are restored exactly.
The next investigation should use a cheap match-level signal rather than
applying address hoisting unconditionally or classifying whole files.

Both variants use the verified native compiler SHA-256
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`,
NEON, `-O2`, full static runtime/stdlib and the same cache path. Baseline code
is `c9e80e41`. The candidate computes current/candidate pointer bases once
before its 64-bit comparison loops and removes a redundant overlapping-input
byte-tail branch. No data buffers or compression choices change.

Fifteen alternating pairs and two warmups per variant/input cover all 22
existing fixtures. Every compressed hash matches baseline; system gzip decodes
the first warmup for each variant/input exactly. The pilot's source/input/
executable guards pass. Native and LLVM each pass the existing 10,341-case
regression for both actual production matcher functions, including guard-page
tails, overlapping distances and every full-match mismatch position.

| Input | Baseline ms | Hoisted ms | Time change |
| --- | ---: | ---: | ---: |
| mixed.input | 44.951 | 44.455 | -1.10% |
| source.input | 59.208 | 59.492 | +0.48% |
| text.input | 56.375 | 55.683 | -1.23% |
| asyoulik.txt | 11.107 | 11.316 | +1.88% |
| fields.c | 3.043 | 3.102 | +1.94% |
| xargs.1 | 2.751 | 2.806 | +2.00% |
| periodic-3.input | 55.242 | 54.858 | -0.70% |

These are pilot observations, not confirmed regression estimates. A further
75-repeat comparison included a byte-tail-only variant, whose native/LLVM
bounds checks also pass. That comparison was explicitly stopped at the user's
request after 481 timed observations. Its partial raw tables are preserved;
no complete-cohort, tail-only speed, bootstrap or final source-guard claim is
made for that interrupted run. The process exited with status 130 before the
baseline source was restored. No samples are silently discarded.

The record retains the 660 timed pilot observations, 88 pilot warmups, partial
follow-up rows, exact source variants, drivers, build/check logs and program/
source identities. Binaries and caches are omitted from the evidence archive.
No compiler, stdlib or test source change is retained. Future retained changes
with a confirmed regression must still beat Go or zlib on that same input.
