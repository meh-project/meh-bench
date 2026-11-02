# Bound declared-name registry memoisation

The fresh profile assigned 4.89% root weight to declared-type resolution,
including repeated registry iteration. The candidate caches only immutable
kind/canonical-name answers and negative results, with a 1,024-entry bound.
Every returned SType stays fresh; optional/shared annotations cannot taint a
later lookup. Prefix handling, registry priority, ambiguity order and primitive
fallbacks remain unchanged. Named interfaces register through one invalidating
helper; caching starts only after initial registration. Struct/class membership
is fixed, and layout/defer helpers receiving those maps do not mutate membership.
Standalone states remain uncached for live construction. No allocator limit,
floating-point lowering, output policy or public/runtime ABI changes are made.

Validated checkpoint `730e9306` on `experiment/arm64-declared-names`, based on
`1ef0fbf3`, is retained on main. Fifteen strict assembly comparisons
pass, including callable/interface synthesis, generic shared/nullable types,
widths, machine policies, debug, ASan/TSan and A76. The existing constructor
runner's single lookup image now contains table-driven registry/annotation
cases using actual extracted type/lookup helpers and an independent old lookup
oracle. Direct/LLVM execution passes with zero leaks; no new permanent runner.
The sparse checkout initially omitted the existing class_identity fixture;
the completed lookup rows were preserved and only the unfinished constructor
family resumed after restoring that directory. The candidate also passes the
complete family. Test table formatting was verified in that candidate run.

Seven alternating warm full-compiler pairs use the immediate predecessor with
matching normal-runtime/static/unstripped builder flags. The full-runtime
workload is fixed, with one worker/shard, generic/neon, own warmed role caches
at one activated pathname and separated cold observations. Original pairs 1–3
were kept and 4–7 appended without repeating observations.

| Metric | Baseline | Candidate |
| --- | ---: | ---: |
| Median wall seconds | 33.18 | 30.98 |
| Median user seconds | 29.86 | 28.44 |
| Median system seconds | 3.20 | 2.56 |
| Median peak RSS bytes | 851,410,944 | 851,492,864 |
| Generated compiler bytes | 8,957,360 | 8,957,360 |
| Symbol-bearing builder bytes | 9,731,632 | 9,732,208 |

All seven pairs favour the candidate (2.55–7.87%); median paired saving is 4.44%.
Role medians differ by 6.63%; user CPU medians improve 4.76%. Kernel peak RSS
increases by 80 KiB (0.01%). This is not a RAM-saving claim. Producer size rises
576 bytes; complete generated compiler content and size match under the existing
UUID/signature normalisation. Runtime objects repeat within roles and match
across roles after the established exact wrapper-key normalisation.

Three-generation static self-host with fresh caches at a fixed pathname reaches
the normalised stage-two/stage-three fixpoint (44/43/42 seconds, diagnostic
observations). Normal static candidate size is 8,956,672 bytes, 128 bytes above
the predecessor. Existing allocation/frame, direct/LLVM machine-unit and stack
migration, gzip and cancellation checks pass. All thirteen workloads pass fresh
candidate and immediate-predecessor builds, complete-image comparisons and
semantic checks. Original baseline/LLVM identities and individual runtime
measurements are authenticated and retained in `original-programme-runtime.tsv`;
identical generated code carries no new runtime-speed claim. ARM64 backend cache
revision 22 remains unchanged because generated output is equivalent.

Separate resource runs pass fresh observer calibration, clock/sample conservation
and closing source/tool/producer guards. Builder section contents grow by 2,059
bytes; output sections are identical. Build/statement entry frames remain
7,200/2,464 bytes (static sizes, not maximum stack usage). Kernel peak RSS is
851,427,328/851,492,864 bytes; physical footprint peaks are
843,973,544/843,989,952 bytes. Periodic native and process-tree observations are
reported independently in `resources.tsv`: PS misses both transient root peaks,
and tree sums can count shared pages repeatedly. Heap bytes and allocation counts
remain unmeasured. Diagnostic reachability time falls from 3.626 to 2.965 seconds
and direct emission from 13.187 to 12.713 seconds; these single phase observations
are not additional benchmark samples. External assembly remains about 6.4 seconds.

Raw evidence preserves source patches/identities, commands, individual samples,
first-three snapshots, compiler/tool guards, actual-helper inputs and assembly.
Future amd64 can use the same immutable-resolution/fresh-wrapper boundary with
its own registry invalidation proof. Larger ordered-fact and allocation targets
remain open; no amd64 performance claim is made.

Screen, self-host and final validation archives passed independent complete
extraction, inventory, size/SHA and closing-original checks (386, 42 and 870
regular files respectively). Retirement receipts record completed role/stage/
dependency caches, the restored frozen library and duplicate resource outputs.
Restore archive-only paths before replaying their historical manifests. Producers,
the normal third generation and raw observations remain working. No permanent
overlapping runner was added. The kernel team's separate retest confirms mutable
data ENCL3 output returns 42 at 512 MiB, 5 GiB and 16 GiB; this optimisation does
not alter that already committed fix.
