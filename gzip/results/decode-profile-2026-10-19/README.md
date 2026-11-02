# Profile the remaining streaming decode costs

These diagnostics use the code at `55ff6774`, after the four-change decoding
streak. They introduce no production change or application speed claim.
The following compiler optimisation is investigated separately.

## Streaming profiles

On Apple M1 Max and macOS 26.7.1, a fixture repeats complete file-to-discard
gzip decoding 1,800 times, opening and closing its source each time. Every
iteration checks completion, trailer validation and decoded byte count.
The mixed input contains 7,999,998 bytes; random and text contain 8,000,000
bytes each. Compressed input hashes match the preceding benchmark corpus.

The fixture uses the pinned compiler with SHA-256
`26fbc5dda3d24f275f04320b14a5e3b76d8420239afb0916ea5ec60b5cf4eaaa`,
NEON, `-O2`, full static runtime/stdlib and `--strip=never`. It retains normal
optimisation. `/usr/bin/sample` samples each live process for three seconds
at one-millisecond intervals, outside the sandbox as required for process
inspection. All three fixture processes subsequently finish successfully.
Profiling, builds and microbenchmark timings run separately.

| Input | Main-thread samples | Native CRC leaf samples | CRC share |
| --- | ---: | ---: | ---: |
| Mixed | 2,505 | 525 | 20.96% |
| Random | 2,497 | 597 | 23.91% |
| Repeated text | 2,516 | 458 | 18.20% |

These are sampled shares of this repeated application workload, including
stream and file handling, rather than exact component timings. Random input
also has 1,375 leaf samples in the stored-copy loop's `.Lmeh970` label.
The symbol table and disassembly place that label inside
`gzipInflateStored`. Its unrolled word copies still emit repeated stack
spills and reloads for raw addresses, values and constant offsets. This
provides a separate compiler optimisation target.

## Rejected CRC loop unrolling

The existing hardware CRC loop handles eight bytes per iteration. Two private
alternatives use paired loads and process 16 or 64 bytes per iteration, while
retaining its eight-byte and byte tails. They keep the same serial checksum
dependency and require no heap storage. Neither alternative is retained.

A standalone C++ harness compares all three implementations with an
independent bitwise IEEE CRC reference, using 32 starting offsets, lengths
0–1,024 and four initial states. It also checks split updates, null/empty
handling and every length through a page against protected adjacent pages,
at both ends of the accessible page. All 163,970 reference cases pass for
every implementation, including split and guard-page checks.

The harness then measures nine buffer sizes with two warmups and 31 rotating
rounds of baseline, each candidate and an identical-function baseline control.
Each timed batch processes 16 MiB, with at least two calls. Large buffers show
no useful improvement: at 32 KiB, time changes are +0.02% for the 16-byte loop
and -0.26% for the 64-byte loop; at 8 MiB they are +0.01% and +0.03%.
For eight-byte calls, both candidates cost about 50% more in this harness.
This rejects simple unrolling as a useful application optimisation; it does
not assess independent CRC streams or polynomial folding.

`profile-summary.tsv` and `crc-summary.tsv` retain the summaries; all 1,116
timed batches are in `crc-samples.tsv`. `evidence.tar.gz` includes sampling
reports, symbol/disassembly maps, fixture/harness sources, all three assembly
versions, drivers, checks and logs. Executables, caches and copied input data
are excluded. `SHA256SUMS` covers each published file except itself.
