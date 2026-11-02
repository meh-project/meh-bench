# Validate worker-start locking and narrow its memory cost

The runtime now uses the existing concurrent-count mode for lock and state
transition eligibility. This mode is published before native thread creation,
so a new worker cannot bypass locks while its creator has yet to increment the
successful-thread count. Channel/select, scope-group, wake, state, park and
discovery paths use that mode. Initial publication and wake checks use worker
array presence: the mode remains enabled after a failed creation attempt, but
a discarded empty array must allow creation to be retried. Actual counts still
control joining and reporting. Descriptor, context and calling ABIs are unchanged.

The published mode is written before `pthread_create`, is visible through that
creation synchronisation, and is never disabled. An all-failed creation has no
new observer and retains the atomic protocol for future attempts. A partial
pool retains its array and created-thread count under the existing contract.
After joining, the lock storage remains available. Unlock still uses the
existing CAS: a cooperative entry can be followed by a callback that enables
concurrent mode, so a zero lock word must remain zero on exit.

The permanent `tests/toolchain/coro_worker_start_test.sh` makes a private copy
of the supplied library and inserts a bounded creator/worker C atomic handshake
before count publication. It tests the actual lock helpers through the existing
unsupported benchmark hook. Seven lock cases cover state, wake, channel,
scope-group and select pairs/orders including duplicate channels. Native and
LLVM dynamic workers 1/2/4/10 and fixed-one builds pass. Restoring the former
guards in the disposable copy produces mask 0 instead of 127. Separate full and
partial creation failures verify mode retention, empty-array retry, partial-pool
retention and subsequent registered spawn/join. The seven builds pass 21 bounded
checks with zero managed leaks. No probe hooks enter production runtime code.

Expanded native/LLVM checks pass 72 fixture/worker combinations: scoped owner
cancellation, mutex/waitgroup cancellation, join waiters, overlapping select,
frame roots, arena stress, shallow stack reserve, stack migration and nested
detach, each at workers 1/2/4/10. Fixtures check their own results and the driver
requires successful bounded completion and expected diagnostic output. The
initial driver stopped at a successful shallow-stack run because it incorrectly
required empty stderr; that fixture deliberately reports its RSS delta. The
corrected driver accepts only that numeric line for that fixture, retains the
original failure evidence, and continues. This was a harness error, not a
runtime failure. The earlier three focused safety suites remain in the
[performance checkpoint](../worker-start-locks-2026-10-18/README.md).

## Memory diagnostics

The previous 3,848 ordinary observations remain authoritative for timing and
RSS: no speed gain is established, and numeric RSS grows by 64–80 KiB. Nothing
in this follow-up removes or replaces those results.

Eight preliminary counter runs compare workers 1/4, both variants, with telemetry
off/on. Corresponding enabled runs match raw allocation/free/reuse counts and
coroutine/arena occupancy; startup allocations before telemetry enablement are
outside those raw counters. Occupancy alone is not a migration count.

A separate identical foreign C helper calls `task_info(TASK_VM_INFO)` after the
numeric fixture has reported its ordinary peak RSS. It captures the VM fields
before printing, then records default-zone malloc statistics. Seven interleaved
pairs per worker setting produce 56 diagnostic snapshots (plus eight initial
snapshots). The added helper changes code/link layout, so these runs are not
ordinary throughput or exact attribution of the earlier executable's pages.
Apple's [task-info implementation](https://github.com/apple-oss-distributions/xnu/blob/main/osfmk/kern/task.c)
reads internal/external memory from separate ledgers; its
[pmap implementation](https://github.com/apple-oss-distributions/xnu/blob/main/osfmk/arm/pmap/pmap.c)
accounts external and internal pages separately.

Median resident/internal/external values, in KiB:

Workers | Baseline resident | Candidate resident | Internal, both | Baseline external | Candidate external
--- | ---: | ---: | ---: | ---: | ---:
1 | 1,712 | 1,776 | 912 | 800 | 864
2 | 1,760 | 1,808 | 944 | 816 | 864
4 | 1,792 | 1,840 | 976 | 816 | 864
10 | 1,920 | 1,968 | 1,104 | 816 | 864

Default-zone malloc usage also matches at each worker setting; that covers only
the queried libc zone, not Meh's mmap allocator. Compressed memory is zero.
Footprint medians match through four workers; at ten, candidate footprint is
about 16 KiB higher. These diagnostic RSS gaps are fully accounted for by the
external field. That narrows the lead towards file-backed residency, but does
not identify a particular image, prove zero migrations or explain every byte
of the original binaries. The correctness fix is retained with its measured RSS
cost recorded; it is not presented as a speed or memory optimisation.

A fresh native three-generation compiler fixpoint passes: normalised second
and third outputs match, and compiler/library source guards match before and
after the builds. `fixpoint.sha256` records the digest. Refreshed installation,
protection suites and Linux coverage remain follow-up gates; prior validated
checkpoints do not establish those for this runtime change.

`evidence.tar.gz` retains diagnostics, raw snapshots, drivers, initial harness
failure output, safety logs and fixpoint logs/hashes/markers. Large binaries,
full library copies and caches are omitted. The diagnostic input hashes identify
the actual private variant sources, caller and compiler. The permanent probe
sources are tracked beside the test script. `SHA256SUMS` covers this record.
