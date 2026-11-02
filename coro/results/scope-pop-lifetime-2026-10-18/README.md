# Repair scope-pop tracking lifetime

`coroScopePop` now advances the scope record's first-block pointer before freeing
each completed block, and clears the tail/count before group wait. Later joins
can suspend; cancellation then walks the remaining valid chain. The previous
implementation could leave the record pointing at freed blocks. No ABI, ID,
join ordering or scheduling policy changes.

The permanent `coro_scope_pop_lifetime_test.sh` extracts the actual implementation
and checks its chain at every mock join/wait boundary. Mock frees record addresses
without dereferencing freed storage. Counts 0/1/64/65/128/129 pass on native and
LLVM with zero invalid chains, ordered joins, no duplicate frees, all blocks
released, cleared fields and zero managed leaks. Removing only the head advance
in a disposable negative control reproduces invalid-chain counts 0/1/1/2/65/66.
This proves the lifetime invariant, rather than an observed cancellation crash.

An earlier private end-to-end cancellation probe did not establish its intended
park boundary and is excluded from the correctness evidence. Its initial source
also failed the moved-handle check. The discarded probe's sources and failure
logs are retained separately in the archive; those harness failures are not
counted as production runtime failures or passing cancellation coverage.

Current-runtime full-static balanced builds pass twenty bounded runs across both
backends: owner cancellation, nested detach and arena stress at workers 1/2/4,
plus stack migration at four workers. Arena bursts are disabled for these focused
runs. Owner cancellation and arena stress additionally pass eight ASan runs on
both backends at workers 1/4, with empty diagnostic output. The permanent model
and production fixtures cover different properties; neither replaces broader
protection or multi-generation bootstrap checks for future runtime changes.

Separately, the preceding worker-start repair's isolated compiler/tool/library
installation and refreshed ASan, UBSan, direct TSan and both stack-reuse protection
suites completed successfully. Source and toolchain guards match. Those checks
precede this scope repair and are archived separately; they do not establish full
protection coverage for this change. Linux execution remains unverified.

A fresh three-generation native compiler fixpoint against this repair passes:
normalised second and third outputs match, with digest
`933b831de593fd0b45d594c101ee9f544c1813ada74e3a664d3396487f7e1505`.
Compiler/library source guards match before and after the builds.

Refreshed validation against the repaired runtime also passes: seventeen UBSan
checks; eight protected TSan controls on each backend with sixteen required race
reports and an unsanitised ordinary build; and both LLVM/direct stack mapping,
reuse, growth and race suites. A fresh isolated compiler/tool/library installation,
doctor check and installed ASan controls pass, with matching source/toolchain
guards. The permanent lifetime regression additionally passes with the newly
installed compiler and library on both backends, including negative controls
and zero managed leaks. Installation stays under a private temporary prefix.

The private block-reuse candidate is measured separately against this repaired
baseline. No throughput or memory gain is claimed here. `evidence.tar.gz` retains
production build/run logs, input hashes, fixpoint and refreshed installation/
protection logs/guards, plus the earlier worker-start evidence, without binaries,
libraries or caches.
