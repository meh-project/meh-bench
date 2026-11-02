Read-only inspection of the two verified third-generation static producer images. Raw SHA-256 identities, file sizes, llvm-size -A sections, otool load commands/dependencies and derived segment tables are preserved. Binary paths and source contents differ; this is a producer observation, separate from the later fixed-path paired-build output cohort. No new compilers, tests, programmes or performance samples ran during inspection.

Predecessor: 11,580,032 file bytes; 10,845,880 text bytes; 11,339,238 section bytes including zero-fill.
Candidate: 11,596,800 file bytes; 10,850,552 text bytes; 11,343,144 section bytes including zero-fill.
Differences: file +16,768; text +4,672; section sum +3,906. Raw load commands show __TEXT file/virtual size +16,384, unchanged __DATA_CONST/__DATA segment sizes, and __LINKEDIT file size +384 within the same virtual allocation. File growth is exactly +16,384 +384. Do not equate section sums, virtual segment size (especially __PAGEZERO), actual mapped residency, programme RSS, live stacks or heap.

These remain static verification compilers, not dynamic distribution candidates. The storage change does not remove the duplicated dynamic stdlib implementations or fix the experimental shared signal-state split. No speed, RSS or heap improvement is claimed. Measure runtime and compiler costs using separate controlled cohorts before promotion.
