# Local evidence retention

On 21 October, the previously present temporary worktrees and evidence folders
under `/tmp` disappeared between commands. Direct filesystem checks inside and
outside the sandbox confirmed absence; Git still lists the missing worktrees
as prunable. The cause is unknown. No worktree pruning or deletion was requested
or performed by this recovery.

Committed compiler source, fixtures, raw result tables, summaries, archive hashes
and verification receipts remain in Git. The earlier return-cleanup, application
emission audit and calibrated CPU reports record archives that were independently
extracted and checked when produced. Those raw archives and compiler images are
no longer present at their recorded temporary locations. Historical verification
receipts are not evidence that an archive remains available now. Do not claim
that missing raw traces, logs or binaries can be recovered from the result tables.

Keep new benchmark worktrees, compiler references, caches and raw evidence under
the ignored workspace directory `.bench-work/`. Continue committing concise
source and result checkpoints; keep large local artefacts out of Git. Record
archive hashes and verify extraction independently as before. Copy any archive
intended for long-term off-host retention to durable external storage explicitly;
an ignored workspace directory alone is not a backup.

The uncommitted suffix experiment can be reconstructed from its recorded patch.
Rebuild its immediate main compiler reference from committed source and the
surviving installed bootstrap, then verify a fresh three-generation fixpoint
before another controlled comparison. New measurements must identify these new
images; do not substitute them silently for the missing historical producers.

## Recovered reference

The replacement reference completed three fresh static self-host generations at
main revision `0b07b509`, with compiler and standard-library source equal to the
accepted `0e7f777b`. The copied bootstrap compiler SHA-256 was
`bd0a4866b9f135303ad266d28342091196aed8995161dea9ab89ea2557ffbd13`;
it differs from the historical bootstrap and was recorded as a new input.
Generic ARM64, the neon pipeline and one worker/shard were used. Each generation
used fresh cache contents at the same active cache pathname.

The second and third generations matched after normalisation. The frontend
reachability fixture and complete existing main-return-status family passed,
including deferred cleanup and coroutine cases on direct ARM64 and LLVM.
Closing source, bootstrap, tool, revision and worktree guards passed.
The retained third-generation compiler is 8,904,784 bytes, SHA-256
`1b673f1996865ccc1de39f908f0937dbc2f4f35fa90f7e4352d4a3c0c8e6ceb4`.
This recovery establishes a new comparison reference; its timings and size are
not substituted into the earlier controlled results.

The local recovery archive contains 23 payload files, including source/tool
identities, generation hashes and validation logs. Every payload hash passed
after independent extraction. Archive SHA-256:
`3e5064bd46326a7f9fc96d832fcd5cca67fe6d64fe38df606d2c75c0989a7dae`.
The archive, final compiler and copied bootstrap remain in `.bench-work/evidence/`.
Completed generation caches, duplicate first/second compiler images and the
extraction copy were removed after verification.

Keep the entire working folder below 3,000,000,000 bytes, as agreed with the
user. It occupied 281 MB after this checkpoint. Retain current producers and
verified compressed evidence; promptly remove completed caches and duplicate
artefacts when they are no longer needed.
