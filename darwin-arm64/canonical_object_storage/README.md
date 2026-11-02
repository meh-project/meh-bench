# Canonical object storage

This is a preserved diagnostic suite for the rejected widening experiment on
`experiment/arm64-canonical-storage-rejected`. Its full-word private-layout
oracles intentionally do not describe main's restored compact integer fields.
Do not use it as a release gate for the compact layout. Historical validation
and the measured regression are in
`selfhost/results/arm64-object-storage-2026-10-20/`.

Run `MEHC=/path/to/current/mehc bash darwin-arm64/check_canonical_object_storage.sh`. Set `MEH_OBJECT_STORAGE_SANITIZERS='none address undefined thread'` for the full sanitiser matrix.

Independent C shadow layouts check full integer slots, boolean padding, sentinels, managed pointers, native record results and closure captures on both backends. Compact union tests check local, class, list and global roots, manual reads and writes, compound assignments, detached copies, temporary parents, five-field children and surrounding bytes. Repeated work checks raw allocation balance as well as the object leak report.

The wide-record fixture crosses offsets 4,088, 4,096 and 4,104, checking inline packing, reads, detached materialisation and compound assignment on both backends.

The extra union fixtures currently run on direct ARM64. LLVM has existing defects in union list indexing, nested inline lvalues and whole nested-child assignment; `MEH_OBJECT_STORAGE_BACKENDS=llvm` explicitly reproduces these failures. This limitation does not count as passing LLVM coverage. The ordinary object oracles run on both backends by default. These fixtures inspect the compiler's private representation, without extending the public opaque-class ABI.
