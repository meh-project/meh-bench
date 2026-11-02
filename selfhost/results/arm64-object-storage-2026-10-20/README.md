# ARM64 ordinary-object storage checkpoint

**Rejected for release.** The confirmed narrow-object regression rejects this
widening experiment. Its compiler changes are rolled back to the pre-experiment
source with backend cache revision v13. A fresh compiler build and the original
retained-object checksum/destructor reproducer pass. Its separate programme RSS
observation is 21,610,496 bytes, close to the predecessor's 21,626,880 bytes;
this is one diagnostic observation, not another runtime timing cohort.
Three fresh static rollback self-host generations pass, with normalised second
and third executables identical. Source, compiler, input, revision and worktree
guards pass. The observed 104/104/103 seconds are correctness-gate observations,
not throughput samples. `rollback-selfhost-evidence.tar.gz` retains the driver,
logs, identities and closing checks. All twenty broader rollback correctness
families and their closing source/tool/library/inventory/revision checks also
pass; `rollback-wider-evidence.tar.gz` retains those logs and drivers. This covers
full union sanitiser matrices, allocation/frame policy, UBSan/ASan, both shared
C ABIs, interface/record ABIs, closures, callbacks, coroutine calls/scopes/growth/
cancellation, raw memory and gzip. The two gzip core backends share one helper
matrix. Rejected full-word private-layout oracles remain excluded. No release
is being published by this checkpoint.
The experiment is preserved on `experiment/arm64-canonical-storage-rejected`.
The following report and fixtures describe the historical experiment, not an
accepted layout or a release gate. The later compiler-build comparison was
stopped after four complete warm pairs; it is not a seven-pair result.
`rollback-evidence.tar.gz` preserves the interrupted run, its original status143
and explicit interruption record, the compiler-only rollback patch, and fresh
build/reproducer identities, sources, drivers, logs and resource observations.
It excludes binaries and dependency caches. No release acceptance is inferred
from the partial compiler timings, and no installed compiler was replaced.

This working checkpoint puts direct ordinary integer object fields in the same eight-byte slots used by LLVM. Boolean fields remain bytes, compact union overlays retain their declared widths, and raw/container widths are preserved. Escaping inline record values materialise ordinary storage; scalar reads access compact bytes directly. Field writes retain their local/global/class/list owner, and large displacements use validated address formation. The direct backend cache revision is v12.

This is the storage-only change. The experimental shared stdlib import policy and its unresolved shared signal-state defect are not included. Floating-point lowering and public/runtime ABI contracts are unchanged.

Completed validation at this checkpoint:

- A fresh static compiler build, with source, fixture, producer and revision guards.
- Three fresh static self-host generations; normalised second and third executables have identical content. Observed times of 101, 100 and 99 seconds are validation observations, not performance samples.
- The full focused storage matrix in normal, address, undefined and thread sanitiser modes. Native layout oracles and wide boundaries run on both backends. Existing LLVM union-list/nested-child failures retain the explicit exclusions documented in the focused runner.
- The completed broader gates recorded in `checkpoint/completed-gates.txt`, including full union matrices, library-path policy, frame/pipeline checks, arithmetic and memory sanitiser controls, C/interface ABI, callbacks and coroutine checks.

The broader run was still processing gzip when this checkpoint was requested. Remaining tests, final source/tool guards and controlled compilation/runtime/memory comparisons are pending. A checkpoint is not a performance acceptance decision. In particular, retained objects with narrow fields need a separate cost control; the usual ownership workload uses an `int64` field and does not expose that layout change. No speed, RSS or heap benefit is claimed.

The running verifier records its starting HEAD. This user-requested checkpoint intentionally advances HEAD without changing any compiled source bytes. Preserve its original result and, after it finishes, audit the complete source inventory/content and tool/library identities against the original manifests. A revision-only guard failure must be reported separately from semantic test results; do not silently relabel it a successful original run or repeat passed builds merely because of this commit.

For future amd64 lowering, keep source width, ordinary storage and compact views distinct. Check address encodings separately from load/store offsets, and use target-specific register and displacement rules.

The rejected widening is also a warning for future amd64 layout work: adopting
LLVM's ordinary slots can increase retained-object memory even when a compiler
workload barely changes. Require a retained narrow-field cost control alongside
the existing `int64` ownership workload before accepting such a layout policy.

## Completed broader run

All 22 test drivers subsequently returned success. The unchanged original runner
exited with status 1 at its dirty-diff comparison: checkpoint `9067d392` had
committed those exact input bytes, so its original non-empty diff became empty.
The unequal HEAD condition did not stop this Apple Bash 3.2 run; the external
`cmp` did. The original status and logs remain in `validation/`.

The independent audit passes all original closing source/tool/library checks,
the complete source inventory and content comparison, checkpoint ancestry, and
the unchanged tracked tests tree. It uses explicit conditional failure paths and
records `CHECKPOINT_AUDITED`; it does not rewrite the original run as a pass.
No compiler builds were repeated for this metadata transition. Known excluded
LLVM union-list/nested-child cases remain outside this coverage.

Static third-generation producer inspection observes file growth from
11,580,032 to 11,596,800 bytes: one additional 16 KiB text segment page and 384
bytes of link metadata. Actual text grows by 4,672 bytes and the section sum by
3,906 bytes. These images have different build paths; this is separate from a
controlled fixed-path comparison, dynamic distribution size, RSS or heap usage.

The subsequent [retained narrow-object measurements](narrow-object-cost/README.md)
confirm a workload-specific cost: 6.62% median paired runtime slowdown across
fifteen pairs, and separate programme RSS rising from 21,626,880 to 37,634,048
bytes. This is not compiler memory or heap-byte volume. Performance acceptance
remains open; the standard thirteen workloads and compiler-build comparisons
remain pending. This working checkpoint does not justify accepting the trade-off.
