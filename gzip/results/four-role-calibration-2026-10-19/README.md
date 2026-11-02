# Four-role executable-frequency calibration — 19 October 2026

This separate diagnostic did not reproduce a confirmed loss: all 28 comparisons have paired and pooled-median-ratio 95% intervals that include or touch zero. It does not establish equivalence, justify retention, or erase the earlier losses. No production CRC change was retained. The existing single-init decision remains separate.

The measured apps are the unchanged, original metadata-confounded executables. They are **not** the later neutral rebuilt apps. Their exact compiler, source, input and executable identities are preserved in `drivers/role-identities.tsv`, `provenance/endpoints/`, each cohort configuration and source-guard manifest. No executable, build cache, input, decompressed output or other payload is included here.

## Primary results

Positive percentages mean candidate slower. The paired statistic is the median of within-round percentage changes, comparing the two candidate observations' median with the two baseline observations' median. The second statistic is the percentage ratio of pooled candidate and baseline medians. Nanosecond medians below are pooled across both roles of the corresponding executable.

| Cohort | Baseline / candidate median ns | Paired change, 95% CI | Pooled median ratio, 95% CI | Baseline / candidate median RSS bytes |
| --- | ---: | ---: | ---: | ---: |
| CRC v5, coroutine grammar | 379000 / 380000 | +0.128127% [−0.126103, +0.270636] | +0.263852% [0, +0.529101] | 2211840 / 2228224 |
| Old single-init, memory cp | 413000 / 413000 | +0.118625% [−0.302730, +0.369458] | 0% [−0.479616, +0.977995] | 1687552 / 1687552 |
| Old single-init, memory lcet10 | 4412500 / 4410000 | +0.033905% [−0.119384, +0.148588] | −0.056657% [−0.181118, +0.136085] | 2244608 / 2244608 |
| Old single-init, memory sum | 565000 / 565000 | −0.043821% [−0.266087, +0.264434] | 0% [−0.177305, +0.177936] | 1671168 / 1671168 |

`comparisons.tsv` contains all 28 comparisons, full numerical precision, per-role medians, RSS, observation counts and both confidence intervals. For each cohort it includes the pooled comparison, the two same-executable role calibrations, and all four candidate-role versus baseline-role comparisons. `primary-results.tsv` selects the four pooled rows.

## Roles, order and statistics

Baseline roles B1/B2 invoke exactly the same baseline executable path and SHA256. Candidate roles C1/C2 likewise invoke exactly the same candidate path and SHA256. Every round therefore executes baseline twice and candidate twice. Role names are labels, not distinct builds.

The Williams rows are W0=[B1,C1,C2,B2], W1=[C1,B2,B1,C2], W2=[B2,C2,C1,B1], W3=[C2,B1,B2,C1]. Their exact 12-round cycle is [0,3,3,2,3,0,1,2,2,1,1,0]. Across a complete cycle every role occupies every position three times, every one of the 12 directed predecessor-role pairs appears four times including the cycle boundary, and each executable kind executes 24 times. The saved schedule audit and portable audit verify these properties.

Each cohort has 12 saved warmup rounds. CRC grammar uses 1872 measured rounds (156 blocks); each memory cohort uses 420 (35 blocks). There are 12,528 measured rows and 192 warmup rows. Raw rows preserve round, block, position, preceding role and executable kind, paths, SHA256, elapsed nanoseconds and RSS. Memory output filenames have equal lengths across roles.

Both confidence intervals use 10,000 bootstrap draws, seed 20261018, sampling complete aligned 12-round blocks jointly across all roles. No individual runs or independently sampled arms are used. Standard even medians average the two middle values. Sorted bootstrap endpoints use indices 250 and 9749. `drivers/statistics.rb` is the exact analysis implementation; synthetic tests and their logs are retained in `drivers/audit.rb` and the preparation audit logs. Reports started only after all four timers terminated.

## Guards and scope

The original source, build, compiler, program and selected input identities were guarded before and after timings, alongside the new driver seal. Memory outputs were checked by SHA256; coroutine output was checked for count, successful CRC trailer and errors. Raw-data identities were sealed before reporting and guarded during reporting. Every timer and report terminated successfully; see `drivers/run.log`, `drivers/run.status` and per-cohort status/configuration files. The portable audit validates the archived copies without invoking any application or requiring the original machine paths.

This protocol corrects the physical executable frequency and role ordering limitation of the earlier three-role experiments, which executed one physical baseline twice and candidate once. Order, frequency and statistical protocol changed together. These observations identify no causal cache mechanism. Embedded source/cache path metadata and associated binary differences remain in these old endpoints. The CRC candidate still uses 16 KiB more median RSS for grammar. Confidence intervals touching zero are not proof of no effect; small effects remain plausible.

The earlier three-role CRC and single-init losses remain valid observations under their original protocols. In particular the old single-init extended experiment observed memory lcet10 and sum losses against both serial controls; cp was neutral. This diagnostic neither replaces those records nor retrospectively changes a HOLD decision. Later neutral-app experiments are distinct evidence and are not included in these timings.

## Earlier records and provenance

The committed CRC record is [CRC parallel findings at ff49e4b7](https://github.com/Urethramancer/meh/blob/ff49e4b7/bench/gzip/results/crc-parallel-2026-10-19/README.md). It preserves the rejected variants and raw/integration/extended/six-order data. Its full archive is intentionally not duplicated here.

The exact current private records referenced during preparation are:

- Historical single-init HOLD: `/tmp/meh-single-init-20261019/publication/single-init-2026-10-19`.
- Neutral endpoint byte-identity controls: `/tmp/meh-single-init-neutral-20261019/record`.
- Complete byte accounting: `/tmp/meh-crc-scalar-20261019/single-init-audit`.

`provenance/private-record-identities.tsv` records every file's exact path, byte length and SHA256 in these directories as observed during preparation. These are provenance references, not placeholder public links or copies of the old bundles. `provenance/copied-artifacts.tsv` maps each copied evidence artifact to its original path, size and SHA256. Absolute historical guard paths describe the original experiment; archive integrity uses relative paths in this publication's SHA256SUMS.

## Offline checks

From the extracted evidence directory run `ruby tools/verify.rb`. It checks relative SHA256SUMS, exact row counts and schedule/predecessor/program identities, successful statuses, all 28 comparison rows and their interval classification. It executes no benchmark, compiler or application. The original measurement drivers retain their explicit timing gate and no-overwrite protections; this publication is an evidence record, not an instruction to rerun them.
