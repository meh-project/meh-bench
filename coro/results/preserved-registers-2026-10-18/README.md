# Preserved-register forwarding follow-up

This record covers scalar forwarding from preserved sources after `b30ee605`.
It remembers an adjacent copy's preserved-register source when storing an
expression temporary. A subsequent load can use that source if the original
expression register has changed and the preserved source has not. Existing
stores, call/unknown-memory/control-flow barriers, ABI registers and coroutine
stack-relocation rules remain. These measurements do not establish a scheduler
change. Current-source focused checks and the subsequent compiler pipeline-cost
comparison pass; old/new builder timing and a refreshed full native fixpoint
remain open.

The preserved baseline compiler SHA-256 is
`e4a6f478872bb0957932f6629c61fca511e3405e85590cb28a77ee98dd3cac2c`;
the first candidate is
`735be047b645b155f2b7ffe1fc34760877fc124c575951bed62b763d3c3777bb`.
Sources and programmes remain in `/tmp/meh-codegen-overhaul/preserved-carriers`.
The candidate's recorded three-generation normalised fixpoint passed before the
compression diversion. The compiler was subsequently exercised on the current
compression sources; see `bench/gzip/efficiency.md` for separate codec results.
No changes to the scheduler are included here.

Following the compression updates, native/LLVM machine and allocation units,
all 32 coroutine leaf worker/arena combinations and 69 argument/FP/cancellation/
reuse/stack/trace runs pass with zero leaks. The separate
[compiler pipeline-cost record](../../../selfhost/results/codegen-2026-10-18/README.md)
retains seven complete current-input builds per pipeline, preparation/diagnostic
runs, source guards and provenance. That one-builder experiment does not isolate
the forwarding pass's effect on compiler execution speed.

## Numerical work

Eleven rotating repeats at 1/2/4/10 dynamic workers run the unchanged four-task
`bench/coro/meh/numeric_leaf.meh` workload, with 16 million iterations per task.
`numerical-samples.tsv` retains raw values and `numerical-summary.tsv` its
original summary. Integer medians improve by 21–22%, in addition to the earlier
leaf-allocation improvement. Floating-point medians remain effectively flat.
Peak RSS matches baseline. Both numerical families remain slower than LLVM.

An initial floating-point p95 increase was investigated with 51 rotating
repeats, kept in `floating-tail-samples.tsv`. Times below are milliseconds;
KiB means 1,024 bytes. The peak RSS column is the median process-reported peak
and is identical between baseline and candidate. BSD time's independently
accounted median peak also matches (1,792/1,920/1,968/2,112 KiB respectively).

| Workers | Baseline / candidate median | Baseline / candidate p95 | Peak RSS, KiB |
| --- | --- | --- | ---: |
| 1 | 150.342 / 150.320 | 156.148 / 155.772 | 1,696 |
| 2 | 113.034 / 113.449 | 116.945 / 117.498 | 1,744 |
| 4 | 113.288 / 113.170 | 117.462 / 117.105 | 1,776 |
| 10 | 113.494 / 113.336 | 116.862 / 117.303 | 1,904 |

The median and p95 differences stay within 0.5%. The earlier tail increase does
not repeat in this collection. Original observations are retained, not filtered.

## Registered lifecycle controls

The baseline and candidate fanout/spawnwarm caller objects and normalised full
executables match. An additional fifteen alternating pairs run the **same
baseline executable at the same absolute path** for both labelled groups.
`identical-control-samples.tsv` preserves every count, timing and process peak
RSS. Both workloads retain registered spawn/detach semantics and run 10K/100K
tasks at 1/2/4/10 dynamic workers. All 480 executions completed with the expected
counts and empty stderr; executable hashes matched before and afterwards.

The identical control's 10K fanout median changes 5.833 → 7.618 ms at four
workers (+30.6%), and its 100K fanout median changes 33.082 → 38.582 ms at two
workers (+16.6%). Thus these worker counts can show substantial order/host
variation without any generated-instruction change. This does not prove every
observed difference is noise or establish a scheduler speedup. Preserve this
control alongside the treatment comparisons when assessing regressions.

`floating-tail-summary.tsv` and `identical-control-summary.tsv` summarise the
longer floating-point collection and control. They report median/p95 time and peak RSS in KiB;
raw sample files keep byte counts. The source scripts, per-execution stdout,
stderr, resource accounting, source snapshots and hash checks remain with the
original artefacts in `/tmp/meh-codegen-overhaul/preserved-carriers`.
