# Preserve registers during stack migration

An LLVM coroutine using the default arena could lose integer arguments when
its stack grew. A CRC ABI check first exposed a length changing from 32,769
to zero. The original serial CRC and the preceding compiler reproduced the
failure; an integer-only argument test reproduced it without CRC or SIMD.

The migration trampoline saved registers below the frame address passed to
`coroMorestack`. When the frame penetrated below the arena base, migration
copied from that address upwards. The saved registers were omitted, but the
trampoline restored them from the destination anyway.

## Repair

Place the migration anchor before every saved word needed on return. The
matching ARM64 and x86-64 stubs on Darwin, Linux, FreeBSD, NetBSD and OpenBSD
use the corrected layouts. Operating-system stack-limit handling, migration
policy, entry-point signatures and frame allocation sizes remain unchanged.

| Architecture | Anchor and restore layout |
| --- | --- |
| ARM64 | Keep the 64-byte allocation. Put FP/LR at offset 16 and x19/x20/x21 at 32/40/48. Return with SP at the relocated anchor plus 48. |
| x86-64 | Keep the 80-byte allocation after saving RBP. Put the copied FP/return pair at its beginning, followed by the seven saved registers. Restore SP to the relocated anchor plus 96. |

The x86-64 original FP and return slots remain intact while policy runs, so
the existing frame chain remains valid. Both layouts retain call alignment.
This is a correctness repair; no speed or general memory gain is claimed.

## Verification

The permanent [regression script](../../../../../meh/tests/toolchain/morestack_migration_test.sh)
extracts each production Darwin trampoline and supplies a deterministic policy
that copies exactly `[entrySp, oldTop)` into a separate, poisoned destination.
It checks saved registers, SP, FP, caller-frame contents, reserve/limit arguments
and call alignment. The original ARM64 and x86-64 functions fail with masks
`0x7` and `0x7f`; both corrected functions pass on native ARM64 and Rosetta.
The C and assembly probes live in a separate fixture directory.

All ten complete context sources cross-assemble. The five existing operating-
system assembly suites also pass object and exported-symbol checks for both
architectures. Linux and BSD execution is not tested on this Darwin host.

On the current runtime, native and LLVM pass 32 integer/CRC-ABI configurations:
two fixtures, one/four workers, and arena off/default/4 KiB/16 KiB. Every
execution has exact output and reports zero leaks. Existing stack-migration
and stack-reserve tests pass in both backends. The x86-64 LLVM migration run
under Rosetta reaches the final success marker after all seven cases across
debug, unoptimised and aggressive builds. A separate collector fails afterwards
when assigning a read-only zsh variable, so its raw child exit is unavailable;
the archive preserves this error separately from the successful test log.

The permanent regression is wired into the stage-two runtime matrix. Its
script and the updated matrix driver pass shell syntax checks.

The initial failure used `MEH_ARENA_SIZE=1280`. The runtime ignores values below
1,536, so this exercised the default 1,600-byte class. It was a supported default
configuration. Explicit 4 KiB and 16 KiB arenas passed even before the repair;
larger requested sizes select non-arena stacks and do not prove arena coverage.

Validation uses the compiler from `6490210c`, executable SHA-256
`bddea9b7cb189d4541603d128a353d2119062fc36957270d4172d8a59a15ddd2`,
on Apple M1 Max/macOS 26.7.1. Private wrappers add full static runtime/stdlib
linkage for the compiler outside an installation tree. Initial shared-library
discovery failures and successful retries are retained separately.

## Evidence

The accompanying archive retains fixtures, original/fixed proofs, validation
drivers and commands, logs, status tables and source/compiler identities.
Executables, caches and copied large inputs are excluded. `SHA256SUMS` covers
the published record. No performance benchmark overlaps these checks.
