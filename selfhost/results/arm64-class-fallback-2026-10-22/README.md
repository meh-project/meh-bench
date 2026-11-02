# Bounded class-name fallback memoisation (experimental)

Accepted baseline is indexed-store optimisation `0b739604`, cache revision 22.
The fresh profile in `arm64-cpu-after-local-stores-2026-10-22` attributes 4.43%
inclusive CPU to `arm64ClassInfo`, including 1.56% in map iteration.

Candidate `7c4e4d45` is isolated on `experiment/arm64-class-fallback`.
Exact lookup remains first. A private name-to-descriptor/miss cache is enabled
only after struct registration and admits at most 1,024 names; existing entries
remain usable at capacity. Standalone states default to uncached live lookup.
No mutable type or interface result is cached and no cache revision is changed.
No performance acceptance or main compiler source change yet.

The registry audit found one membership write, during backend registration.
Aliases passed to C record, library record, union layout and deferred-binding
helpers only read membership, including their recursive helpers. Runtime
`mapIter` scans slots in order and does not randomise each traversal. Returning
original descriptors preserves identity and subsequent descriptor mutations.

One batched oracle extracts actual predecessor/candidate helper bodies and
checks independent exact/missing expectations, ambiguous suffixes against the
old helper on the same registry, warm queries, nil results, descriptor identity
and mutation, disabled-cache registry updates, and capacity fallbacks. Both
accepted direct and LLVM builds pass with zero leaked objects. The initial
attempt exposed an unsupported map/nil comparison in the prototype; an explicit
private enable flag resolves it. Original failed output is retained.

A fresh candidate compiler and frontend check pass. Three static generations
at one cache pathname pass the existing normal second/third content fixpoint:
44/44/45 seconds, observations separate from throughput measurements.
Normal third SHA-256:
`e5c69c19cc43ef70dea166374ca2825180b656c9f09e6948e366c51adcb0408f`.
An initial self-host controller stopped before building because its relative
script pathname no longer resolved after changing directory; rerunning the
unchanged controller by absolute pathname passes. Failed evidence remains.

Raw evidence lives in `.bench-work/evidence/arm64-class-fallback`.
Screen archive SHA-256:
`975cd7fd11f2169d8f735f1ceabf35ef3a2f1042ec78923bb11f49402743b50c`.
Self-host archive SHA-256:
`d7ded1d04295702d86b3e3cb25d6447bb1c9058519767114e231e1d9fe3946ed`.
Independent extraction verifies each size/SHA, full stream consumption and
closing originals before completed caches are retired. All candidate producers
remain. Seven serial alternating compiler pairs require cross-producer output
identity and closed source, tool and runtime object guards. Results pending.

To retain the 3 GB work-folder limit and build reserve, four superseded initial
experimental compiler working images (stores, constructor reuse, register
identity and member resolution) and derived normaliser stdout copies were
independently re-extracted from authenticated archives before retirement.
Every exact initial image remains archived; accepted normal thirds and promoted
symbol-preserving main producers remain working files. The current accepted
CPU recordings and XML exports are likewise restorable from authenticated
`09d02dc490aaf0d960575b20f941d6cb2158e630d92a94c432e1501fc4d59051`;
analyses and raw archive remain. Restore retired paths before historical replay.

Retain or disqualify this candidate, then switch directly to the queued Ennui
installation/POOKA/ENCL diversion. No further optimisation candidate first.
No ABI or memory handling work, amd64 performance claim, installed compiler
replacement, push or tag is included.

## Seven paired complete compiler builds

All sixteen full builds pass frontend, whole-output identity, per-role raw runtime
object repeatability, cross-role normalised runtime object equality and closing
source/tool/producer/revision/status guards. Policy is generic/neon, balanced,
full static runtime/stdlib, one worker/shard. Each role has its own dependency
cache contents, activated at the same pathname. Initial empty dependency-cache
observations (45.61/43.94 s) are separate, not physical cold measurements.

| Measure | Accepted | Candidate |
|---|---:|---:|
| Warm wall median | 34.28 s | 32.92 s |
| Warm user median | 30.82 s | 29.58 s |
| Job peak RSS median | 841,646,080 B | 841,662,464 B |
| Frozen-input executable size | 8,873,024 B | 8,873,024 B |

Median paired wall change is **−4.2683%**, bootstrap interval
**[−4.6626%, −3.3908%]**, using the pinned existing `8c1253d6` summary helper.
The 16 KiB RSS difference is effectively unchanged: no meaningful RAM, process
tree, root-only or heap saving is claimed. All generated outputs match under
the established UUID/signature normalisation; no runtime change is expected.
Individual observations and pairs are adjacent TSV files, with no discarded
observations or pooling. The first sandboxed measurement controller stopped
at host CPU metadata collection before any timed build; the elevated full run
passes, and both attempts remain recorded.

Measurement archive SHA-256:
`f2ecffa897fec0a91d40b7d416205e39932865dedcef87cc8ac8dd493646fd90`.
Independent per-file extraction verifies sizes/hashes, full consumption and
closing originals before the two completed caches and exact output/hardlink
aliases are retired. Focused semantics, thirteen-workload output identity and
remaining lifecycle checks are still required before main source promotion.

## Acceptance and main checkpoint

Retained on main as **`a2ee37aa`**, with cache revision 22 unchanged because output
is unchanged. The retained actual-helper unit joins the existing constructor
runner, covering the new cache behaviour with shared native/LLVM setup. Fresh
main compiler, frontend, retained unit and existing identity/qualified/flat class
constructor checks pass with closed source, tool, producer, revision and status
guards. No root or installed compiler was replaced. Normal symbol-preserving
producer SHA-256:
`998b88c7649d326a19b45c344275b143acfc5cc9229e32e5200b0b6e2388cd58`.

All thirteen newly built candidate programmes pass exact semantic expectations
and complete executable identity against authenticated accepted-store images.
The adjacent per-workload table records every result; file sizes and programme
frames remain unchanged. Thus the earlier matched baseline/LLVM runtime results
apply to unchanged candidate images; no extra runtime speed claim or redundant
runtime timing cohort is needed.

Existing allocation and machine/frame checks, direct/LLVM debug/none/aggressive
stack migration (growth and one/four workers), three gzip configurations of
14,504 guarded cases, and both-backend cancellation/scoped-owner fixtures with
one/four workers and 1,280-byte arenas all pass. External stack test temporary
directories are confirmed removed. No new heap measurement is available.

An attempted combined field/closure/identity control stopped on accepted direct
at exit 2. The original, unmodified field-compound fixture independently exits
2 on accepted direct, candidate direct and accepted LLVM: a pre-existing stage-2
coverage gap, recorded separately in TODO rather than attributed to this cache.
All original failures remain. The supported combined identity/borrowed-capture
control passes all three roles with zero leaks. A programme-controller NUL-split
mistake stopped before any programme build; its corrected continuation reuses
the already-passing family rather than rebuilding it. Original attempts and all
closing input guards are preserved.

The actual helper grows 204→337 instructions (816→1,348 bytes), with aligned
fixed entry frame 416→576 bytes. These are compiler-helper costs, not whole peak
stack or user-programme frames. The first experimental symbol image's section
sum grew by 4,261 bytes; the comparable fresh-main producer's loaded section sum
is **8,636,778 versus 8,636,013 bytes (+765)**. Its file remains **9,634,048 bytes**;
normal stage thirds both occupy 8,872,224 bytes. Keep these own-source producer
observations separate from identical frozen-input output costs above. This small
compiler-local cost is accepted for the measured build-time saving.

Validation archive SHA-256:
`59e6576cfc93eb5d5fe6e15176a9b1c9c755a60aa04f71fc3584c9e5e0bfb8ff`.
Every payload is independently extracted and checked by size/SHA/full stream
consumption and closing original before four completed validation caches are
retired. Current normal and symbol-bearing main producers and all useful test
images remain. Inactive whole-Mach-O-equivalent stage/measurement copies and
superseded initial/profile workload images were separately verified before
retirement. The completed accepted-store checkout is archived by committed Git
blob and independent size/SHA extraction; its branch and external producers
remain. Restore its exact pathname/patterns before historical programme replay.

The next work is the requested minimal Ennui linker diversion. No further
optimisation or ABI/memory-handling work is part of that diversion.
