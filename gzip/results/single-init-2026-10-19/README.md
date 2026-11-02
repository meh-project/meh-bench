# Initialise each gzip streaming inflater once

`GzipReader.startMember` constructed an inflater that had already initialised its tables, buffers and scalar state, then called `initReader` again. The one-line change assigns its real bit reader with `self.inflater.br = self.reader`. Construction, member boundaries, ownership and public APIs retain their existing behaviour. [The exact patch](candidate.patch) is included.

The production change is committed as `886411b6`. The controlled confirmation supports retaining this change. Ordinary streaming improves on 21 of 22 inputs under both primary interval estimates; coroutine streaming improves on all 22. The remaining ordinary-streaming source input has a negative paired interval, while its pooled-median ratio interval spans zero. No follow-ups were selected by the predeclared positive-point rule. These results concern these applications and inputs; they establish no general heap or compression speed claim.

## Controlled results

All 44 cohorts use the neutral-path build endpoints, the pinned compiler `bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`, and the f2178407 library endpoint with only the candidate assignment changed. ff49e4b7 is a documentation-equivalent endpoint for the relevant source. Production candidate `gzip/stream.meh` has SHA256 `8b6ca736910d0ffdb6b2147add68295f195ad83cad18d1cbb8927ef9cecc4570`, identical to the tested neutral candidate.

| Input/mode | Baseline pooled median | Candidate pooled median | Paired change, 95% interval | Pooled-median ratio, 95% interval |
|---|---:|---:|---:|---:|
| mixed, streaming | 4.1895 ms | 4.1015 ms | −2.2742% [−2.5303, −1.2788] | −2.1005% [−2.4454, −1.6304] |
| mixed, coroutine | 4.3900 ms | 4.3190 ms | −1.7236% [−2.2494, −1.5482] | −1.6173% [−2.1294, −0.8551] |
| grammar, streaming | 0.3535 ms | 0.2640 ms | −24.8419% [−25.2747, −24.4140] | −25.3182% [−26.4045, −24.6459] |
| grammar, coroutine | 0.3760 ms | 0.2900 ms | −22.5331% [−22.7920, −22.3545] | −22.8723% [−23.4437, −21.9577] |

[All 44 primary rows](controlled-primary-summary.tsv), [all 308 comparisons](controlled-all-comparisons.tsv), and the [empty follow-up selection](controlled-followup-selection.tsv) use the original reports’ six decimal places. Raw integer timing rows are preserved. The selector used those displayed report points; the portable audit separately recomputes point estimates from raw rows and verifies that all 220 eligible unrounded point pairs are also nonpositive. RSS observations decline by 32,768 or 49,152 bytes in streaming and 49,152 bytes in coroutine; this is a process observation, not a general allocation claim.

Four roles use two roles per physical executable. Each cohort has 84 recorded rounds in seven complete 12-round blocks and 12 warmup rounds. The schedule balances role positions and all directed role predecessors, including cycle boundaries. There are 14,784 measured calls and 2,112 warmup calls. Standard even medians average the middle two observations. The paired estimate is the median of per-round candidate/baseline role-median changes; the pooled comparison is the ratio of pooled medians. Both intervals jointly resample complete aligned 12-round blocks, with 10,000 draws and seed 20261018. All seven comparisons, including role calibrations, are retained. All 220 primary/cross-role eligible point pairs are nonpositive. The planned 420-round follow-up selector therefore selects zero cohorts; no follow-up timers ran. See the [calibration record](../four-role-calibration-2026-10-19/README.md).

## Separate provenance and negative controls

The archive keeps the original three-role HOLD publication verbatim, including its pilot (4,752 samples), confirmation (20,592), first cp diagnostic (1,170), and unchanged 37-case extension (43,290). Its confirmed tiny memory losses for lcet10 and sum remain observed results. Every positive estimate and interval tail is preserved. Those comparisons used different cache and output basenames and reused the baseline executable for two roles. They are not combined statistically with the controlled confirmation or dismissed as noise.

The complete independent Mach-O byte-accounting audit is included. It accounts for historical memory-file differences through the cache-path string, 84 pointers to identical shifted strings, one `profileHex` ADR relocation to the same alphabet, UUID and signature metadata. Active function bytes/addresses and all audit tables remain available. This audit does not invalidate the old timings.

Neutral builds used exactly `/tmp/meh-single-init-neutral-20261019/actual-cache` and `/tmp/meh-single-init-neutral-20261019/neutral-app` for both variants. Completed caches were moved to labelled snapshots before fresh caches were created at the same pathname. Apps were copied verbatim to labelled storage without re-signing. Memory and compression baseline/candidate files are respectively byte-identical in their entirety: 246,112 and 340,016 bytes. [All eight identities](neutral-program-identities.tsv) are included. These two modes use identity and correctness evidence rather than timing identical artifacts as different code.

## Correctness and limitations

The archive includes native and LLVM exact-checker sources and successful logs covering 22 original inputs plus nine stored/fixed/dynamic, boundary and concatenated-member edge cases, with strict-zero leak checks. A combined LLVM checker hit its recorded 600-second IR-generation bound; splitting ordinary-memory and coroutine-only checkers resolved that compile-time limitation. Earlier timeout logs are preserved rather than reported as source failures.

All eight neutral apps passed all 22 inputs (176 executions), with exact bytes for memory, byte equality plus system-gzip decoding for compression, and count/trailer checks for streaming. All six decoding apps rejected corrupt CRC trailers. Duration observations from these correctness runs were ignored. Every controlled timed run retained input/program/source guards and count/trailer oracles.

Production gzip/tar and differential suites both terminated successfully, including native/LLVM helper coverage. Their commands, wrapper and logs are archived. Initial attempts failed before helper construction because the default cache could not create a static runtime directory; explicit fresh writable `MEH_CACHE_DIR` paths resolved this environment issue. Both failed logs are preserved. No performance timers overlapped those builds or tests.

## Inspect and reproduce the record

[INDEX.json](INDEX.json) describes provenance and counts. [SHA256SUMS](SHA256SUMS) seals the top-level files; `evidence.tar.gz` has a complete inner content manifest. It contains raw samples, warmups, all reports, original and balanced drivers/seals, neutral build records, exact proofs, the metadata audit and production validation. Binaries, caches, copied inputs/outputs and full library copies are excluded; manifests retain their identities.

Run `ruby audit.rb` beside this README for a portable hash, archive-exclusion, endpoint, schedule, predecessor, sample-count, point-estimate and selector audit. Run `ruby audit.rb --bootstrap` to reproduce every controlled confidence interval from the archived raw rows. Neither command needs the original absolute paths or runs benchmark applications. Binary identities are recorded evidence, not revalidated absent binaries. [COPYING.txt](COPYING.txt) gives exact non-overwriting repository-copy instructions.
