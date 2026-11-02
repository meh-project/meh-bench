# Rune literal correctness checkpoint

The suffix optimisation's full-static strings control exposed an existing direct
ARM64 failure in `strings.strCmpResult`: a rune literal was inferred as invalid.
The unchanged main test reproduced the failure before code generation. A plain
frontend check alone passed because the test function was not reachable there.

Direct lowering now recognises signed 32-bit rune literals, materialises their
decoded code points and accepts them as scalar global initialisers. The existing
LLVM UTF-8/escape decoder was moved unchanged from an `IrGen` method to the shared
compiler helper `DecodeRuneLiteral`; LLVM expression and match lowering use it
too. No second decoder or runtime ABI change was introduced.

The expanded existing Unicode programme then exposed a separate LLVM defect:
`foldScalar` omitted rune literals, causing a valid mutable global to fall back
silently to zero initialisation. Its missing literal case now uses the same
decoder. The direct cache revision is 20; LLVM now records
`llvm-instructions-v1` to invalidate previously cached output.

Verification used the recovered static main producer with SHA-256
`1b673f1996865ccc1de39f908f0937dbc2f4f35fa90f7e4352d4a3c0c8e6ceb4`.
The final source passed:

- Three fresh static self-host generations, generic ARM64/neon, one worker/shard,
  fresh contents at one active cache pathname; normalised second and third
  images matched.
- The complete existing strings family on direct ARM64 and LLVM: 99 checks each.
- The existing Unicode programme on both backends, extended to cover typed and
  inferred locals, mutable globals, return values, signed 32-bit arithmetic,
  escaped newline and two-, three- and four-byte code points. Each printed
  `utf8/unicode ok` with empty stderr.
- Closing source, driver, input-producer, revision and worktree guards.

No test entrypoint or fixture file was added. The earlier direct-only fixpoint
passed but its LLVM global control failed with status 7; it was not promoted.
An initial attempt was stopped during source review and a private-helper naming
error failed compilation before the final implementation. These controls are
retained separately, rather than counted as passing runs.

The final third-generation producer is 8,904,784 bytes, SHA-256
`0715bb47a6125f65057c344b103df94857b65eba5484b52e1a2849bc6f57bfbe`.
This is a correctness checkpoint, not a controlled speed or memory comparison.
The suffix optimisation remains isolated and unmeasured.

Local archives under `.bench-work/evidence/` were independently extracted and
every payload hash checked before removing completed caches and duplicate images:

| Archive | Payload files | SHA-256 |
| --- | ---: | --- |
| `rune-literals.tar.gz` | 28 | `8cfdaf9a5459bba2ac9063fe1f352bfec01e8eac148a04aa168c58df4b94523b` |
| `rune-controls.tar.gz` | 43 | `67eb0823a219a70a6af71650a168c4b16db0869921f9dab2bede3189a5010a17` |

The copied recovery bootstrap, current reference producers and compressed evidence
remain local. Working-folder use fell from 418 MB to 291 MB after cleanup,
below the agreed 3,000,000,000-byte ceiling. No installed compiler was replaced.
