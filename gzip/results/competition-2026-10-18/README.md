# Current gzip compression against Go and zlib

Apple M1 Max, Darwin/arm64, macOS 26.7.1. Meh uses the current verified
self-hosted compiler and checkout library at `6261b8b7`, NEON, `-O2`, full
static runtime/stdlib. References are Go 1.27.2's default gzip compressor
and system zlib 1.2.12 at level 6, built with Apple clang 21.0.0, `-O2`,
`-std=c++26`. Meh has its own fixed policy; compression levels across
implementations are not interchangeable.

Fifteen rotating interleaved samples follow two warmups per implementation
and input. The 22 inputs match the preceding optimisation trial: four
internal fixtures, fourteen pinned corpus files and four short-period
8,000,000-byte inputs. Two noisy Meh p95 observations receive a separate
75-repeat confirmation, five times the initial count. That longer cohort
is used for repeated paragraph and ABC below; other rows use fifteen.

| Input (8 MB unless marked) | Meh ms | zlib ms | Go ms |
| --- | ---: | ---: | ---: |
| Text/random/text | 68.466 | 58.327 | 8.550 |
| Random | 31.598 | 137.157 | 3.978 |
| Compiler source (1.26 MB) | 65.146 | 28.808 | 9.534 |
| Repeated paragraph | 93.477 | 18.868 | 10.871 |
| Repeating A | 91.225 | 16.945 | 10.499 |
| Repeating ABC | 93.109 | 17.686 | 10.815 |
| Repeating ABCDE | 91.430 | 17.206 | 10.537 |
| Repeating ABCDEFG | 91.416 | 17.380 | 10.622 |

Go beats Meh on all 22 inputs. Meh beats zlib on random input only, by
4.34x; Go remains 7.94x faster than Meh there. For mixed input, compiler
source and repeated paragraph, Go is respectively 8.01x, 6.83x and 8.60x
faster. Small inputs expose a larger setup cost: `grammar.lsp` takes
2.660 / 0.098 / 0.107 ms for Meh/zlib/Go.

Meh's output is smaller than Go's on 20 of 22 inputs. The exceptions are
repeated paragraph (33,423 / 31,494 bytes) and spreadsheet (224,515 /
213,436 bytes). Compiler source gives 284,402 / 275,040 / 286,697 bytes
for Meh/zlib/Go. Repeating A gives 9,752 / 7,800 / 15,690 bytes: output
ratio and throughput must be assessed together.

Meh's median process peak RSS is 17.1–39.9% lower than Go's across these
22 fixture executions. For mixed input, RSS is 13.375 / 24.891 / 19.281
MiB for Meh/zlib/Go. These are whole-process observations including
preloaded inputs, runtime and fixture buffers, not intrinsic codec
workspace. The C++ fixture preallocates its output before the timer;
Meh and Go create their output through their ordinary compression APIs.

Timers cover codec operations, excluding input loading and output writes.
Every execution requires successful exit, valid metric/result syntax and
matching output size. Per-implementation output hashes are stable across
repeats. System gzip independently decodes every implementation's output
on every input to the exact original bytes. Corpus hashes and final
compiler/library/fixture/program guards pass. No builds, profiling or
diagnostics overlap timings, and no samples are discarded.

The initial paragraph/ABC Meh p95 values are 121.847 / 121.179 ms. Their
75-repeat checks give 94.386 / 94.154 ms, so those initial tail gaps do
not persist. Both complete cohorts are retained: 1,440 timed executions
and 144 validated warmups. This is a compression comparison; decoder
performance is not remeasured in this phase.

Inspection of the installed Go source and generated ARM64 loop identifies
several concrete implementation differences:

- Default compression selects the specialised level-6 encoder. Its hash
  calculations are inlined; one loaded word feeds short and long hashes,
  and match-interior indexing handles two positions per iteration while
  indexing only alternate short hashes. Meh currently calls insertion and
  hash helpers for each match-interior byte.
- Go retains compatible Huffman tables across input chunks and avoids
  rebuilding and transmitting a new tree when reuse is cheaper. Meh
  rebuilds trees for each compressed 65,535-byte input chunk.
- Go uses packed 32-bit tokens and fixed histograms. Meh uses 64-bit list
  tokens and separate managed frequency lists.
- Go accumulates 48 output bits and flushes them with one wide store.
  Meh's current writer drains complete bytes after each call.

Both implementations already have ARM64 hardware CRC paths. These source
differences identify optimisation targets; this comparison does not assign
percentages of the measured gap to them. The evidence archive records Go
source hashes and its actual level-6 disassembly for this build.

Raw tables retain medians, nearest-rank p95, RSS and compressed sizes.
`evidence.tar.gz` preserves drivers, fixture snapshots, hashes, versions,
commands and logs. Generated binaries, full source copies and caches are
omitted. No production source, version, tag or installed tool changes.
