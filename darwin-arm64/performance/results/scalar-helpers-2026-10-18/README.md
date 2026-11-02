# Automatically inline bounded scalar helpers

The Darwin/arm64 backend now automatically handles small helpers containing
an immutable binding followed by a return, and short branches returning one
of two scalar expressions. It supports full-width signed/unsigned arithmetic,
casts, byte/word loads, shifts, XORs, masks, rotations expressed with shifts
and OR, and leading-zero counts. Literal arguments expose existing constant
division lowering. This phase changes the compiler only. Gzip/deflate source,
block policy and compressed output remain unchanged. No directive is added.

Expansion is deliberately bounded:

- Accept one to eight full-width integer parameters and one full-width result.
  Actual arguments must be matching scalar locals or integer literals. Keep
  effectful argument expressions and narrower conversions out of line.
- Accept at most 32 source nodes, 40 nodes after substitution and depth 12.
  Limit the extended path to 128 expanded nodes per caller. The existing
  16-node scratch-free signed leaf path keeps its previous limits.
- Decline expansion when the caller requires more than 32 scratch words per
  expression level or already has more than 512 local words. Reuse the
  caller's scratch/register machinery; introduce no extra allocatable registers.
- Substitute a local binding only when it occurs once, in the first evaluated
  operand. Preserve eager loads, evaluation order and division traps. Stores,
  loops, managed values and nested user calls remain ordinary calls.
- Preserve the callee's builtin meanings when caller locals shadow casts or
  raw primitives. Retain each statement's source location before combining
  expressions. Preserve the callee's checked-division context.
- Plan expanded scratch requirements before allocating the caller's frame.
  Debug, profile-symbol, TSan and UBSan modes retain ordinary calls.

A 400-argument stress case originally exposed excessive scratch growth; the
pressure limit now retains the call and the programme builds. Additional
regressions cover an initializer's division-trap line and caller callbacks
named `uint`/`uint64`, including the preceding CLZ leaf path.

## Paired gzip results

Apple M1 Max, Darwin/arm64, macOS 26.7.1. Both programmes use the same checkout
stdlib, NEON, `-O2`, full static runtime/stdlib and cache path. The baseline is
the verified compiler from `6261b8b7`:
`d48af5c876516da01dc664d681e1b551a442818b64273dc0e65ac016757d62d3`.

Seventy-five alternating pairs follow two warmups per variant on all 22
existing inputs: four internal fixtures, fourteen pinned corpus files and
four 8,000,000-byte short-period inputs. This is five times the initial
15-repeat pilot. Every sample is retained.

| Input | Baseline ms | Inlined ms | Runtime reduction |
| --- | ---: | ---: | ---: |
| Mixed text/random/text, 8 MB | 69.141 | 55.690 | 19.45% |
| Random, 8 MB | 31.938 | 31.659 | 0.87% |
| Compiler source, 1.26 MB | 65.185 | 61.102 | 6.26% |
| Repeated paragraph, 8 MB | 91.537 | 71.810 | 21.55% |
| Repeating A, 8 MB | 91.835 | 72.120 | 21.47% |
| Repeating ABC, 8 MB | 92.550 | 72.443 | 21.73% |
| Repeating ABCDE, 8 MB | 91.806 | 71.863 | 21.72% |
| Repeating ABCDEFG, 8 MB | 91.827 | 72.012 | 21.58% |

Twenty inputs have paired-median bootstrap 95% intervals entirely below zero.
The mixed, paragraph and four periodic cases improve in all 75 pairs. Other
corpus median reductions range from 0.22% to 8.62%. The smallest two initially
have ambiguous intervals, so a further **375 pairs each** give 0.45% and 0.59%
median reductions for `grammar.lsp` and `xargs.1`. Their paired intervals are
respectively -0.786% to -0.367% and -0.826% to -0.479%. Bootstrap intervals
use 10,000 pair resamples and a fixed seed; they describe sampling uncertainty
within these cohorts.

Identical-file controls use the exact candidate executable under both labels.
Seventy-five pairs on random and periodic ABC give median changes of +0.29%
and -0.18%, with paired intervals spanning zero. Further 375-pair controls on
the two small inputs give 0.00% and +0.04%, also with intervals spanning zero.
No small-input slowdown is hidden by the larger gains.

Compressed hashes match the baseline on every paired execution. System gzip
independently decodes each variant/input warmup to the exact original bytes.
The main 75-pair cohort has equal median process peak RSS on every input. The
375-pair small-input cohort observes one fewer 16 KiB page in the candidate;
no codec allocation, buffer capacity or layout changes. Both gzip executables
are 272,544 bytes. Their instruction sections grow from 207,488 to 207,760
bytes: **272 bytes, 0.13%**.

Full function-range inspection shows insertion-helper hash calls falling from
two to zero, and match-range hash calls from three to one. The latter retains
a call under the expansion budget. Function text grows by 136 bytes each.

## All five requested categories

Each focused kernel performs three million iterations. Fifty-one alternating
pairs follow two warmups per variant; every run must return the same checksum.
These are diagnostic kernels, separate from the registered general suite.

| Kernel | Baseline ms | Inlined ms | Runtime reduction |
| --- | ---: | ---: | ---: |
| Binding plus arithmetic return | 9.572 | 6.956 | 27.33% |
| Short conditional return | 4.864 | 2.697 | 44.55% |
| Unsigned rotation with literal count | 5.430 | 2.821 | 48.05% |
| Binding plus division by literal argument | 14.438 | 9.751 | 32.46% |
| Byte load, shift and XOR | 10.300 | 7.621 | 26.01% |

The candidate is faster in all 51 pairs for each kernel. Their instruction
sections grow by 184 bytes in total. These gains establish the supported
families; the rotation result is not a general 48% programme-speed claim.

## General and coroutine controls

All nine registered workloads pass on LLVM, current native and baseline
native: 27 prepared programmes, then seven samples of five executions per
configuration, totalling 945 timed executions. Native wall-time medians match
the baseline on all nine. Median RSS is equal or 16 KiB lower. Instruction
counts and mnemonic sequences match; independently linked address operands
produce different raw instruction-section hashes, retained in the archive.
No general-throughput gain is claimed.

All twelve existing coroutine programmes have identical normalised executable
bytes between baseline and candidate. The scheduler and runtime are unchanged;
this phase makes no scheduler-throughput claim.

## Current competition

The final self-hosted compiler is compared with Go 1.27.2's default gzip and
system zlib 1.2.12 level 6, using the existing fixtures. Fifteen rotating
three-way repeats follow two warmups on all 22 inputs. A further 75 repeats
confirm mixed input, paragraph and ABC; those rows use the longer cohort.

| Input | Meh ms | zlib ms | Go ms |
| --- | ---: | ---: | ---: |
| Mixed | 54.448 | 57.944 | 8.493 |
| Random | 31.548 | 137.253 | 4.179 |
| Compiler source | 60.269 | 28.749 | 9.539 |
| Repeated paragraph | 71.543 | 18.372 | 10.526 |
| Repeating ABC | 71.338 | 17.347 | 10.528 |

Meh now takes 6.03% less time than zlib on mixed input and is 4.35x faster
on random input; these are its two wins out of 22. Go remains faster on all
22, including 6.41x on mixed input and 6.80x on repeated paragraph. Meh's
output is smaller than Go's on 20 of 22 inputs. Median process RSS is lower
than Go's on all 22, by 16.8–40.6%; these figures include runtime and
preloaded input/output buffers. The C++ fixture preallocates output before
timing; Meh and Go use their ordinary allocating compression APIs.

Decoded output is identical across implementations. Compressed streams differ.
Ratio is unchanged by this compiler work: paragraph output remains
33,423 / 31,231 / 31,494 bytes for Meh/zlib/Go, and compiler source remains
284,402 / 275,040 / 286,697. The separate
[larger-block trial](../../../../gzip/results/block-size-2026-10-18/README.md)
can match zlib on repetitive inputs but is rejected as an unconditional policy
because it substantially regresses mixed-input speed and memory.

The initial 15-repeat paragraph p95 of 96.804 ms becomes 73.798 ms in the
75-repeat confirmation; ABC's confirmed p95 is 73.538 ms. Both complete
cohorts remain available. No builds or profiling overlap timings, and no
samples are discarded.

## Verification and provenance

The final compiler is verified through three native generations. Second and
third normalise to
`a05db0c1ff3f2f58e4a0cd154ed11f0056721277e5736b889d62a8abd7fc9b1a`.
Third-generation compiler SHA-256:
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`.

The principal 75-pair/kernel cohorts precede the final caller-name guard.
Their exact compiler sources and manifests are retained. The final compiler
reproduces both timed candidate executables after normalising Mach-O
signatures/UUIDs. The timed kernel binary is also rebuilt to its exact original
SHA-256 before comparing with the final compiler. The 375-pair confirmations
and fresh competition use the final compiler's code.

The scalar acceptance check now invokes the new regression script. Verification
passes stack, locals, NEON and LLVM execution with zero leaks; short signed
and unsigned branches; unaligned 8/16/32/64-bit loads; literal propagation;
side-effect and duplicate-binding fallbacks; caller budgets; large frames;
cast-name hygiene; source-labelled initializer traps; debug/profile/UBSan/TSan
object checks; and coroutine execution. The existing scalar/coroutine suite
passes, as do native/LLVM gzip differential, length-258/Huffman/bounds checks,
4,436 sampler cases and 10,341 guarded matcher cases. The final self-hosted
compiler passes streaming/tar interoperability and the scalar fixture. Native
and LLVM each pass the existing crypto suite's 105 checks, including SHA-2,
HMAC, HKDF, ChaCha20-Poly1305, AES and signature/certificate vectors.

Raw tables include every timing, p95, RSS and compressed size. The archive
preserves drivers, source snapshots/patches, identities, normalisation proofs,
full source/input guards and verification/build logs. Generated binaries,
full standard-library copies and caches are omitted. No installed tools,
versions, tags or public APIs change.
