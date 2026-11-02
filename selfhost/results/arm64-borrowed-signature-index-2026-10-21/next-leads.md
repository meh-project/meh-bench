# Read-only allocation audit during the ordinary build pairs

No build, profiler, test execution or candidate source edit ran concurrently
with the compiler pair harness. The following only reads current source and
retained evidence; these are leads, not new measured improvements.

The fresh calibrated warm CPU profile attributes HasPrefix 3.693% inclusive and
Contains -> IndexOf 2.972%. Both still copy strings to byte lists. A no-copy
HasPrefix byte-index loop analogous to the accepted HasSuffix implementation
is the simpler independent CPU candidate. Existing strpkg boundary rows already
exercise both prefix and suffix, default empty, UTF-8, NUL and high bytes. Do not
add another permanent controller or combine it with the current identity index.

A potentially larger memory lead is assembly finalisation, independently of
AST-header pruning. Existing emitter source appends function strings to
sourcePieces, joins them into source, and retains sourcePieces until function
return. It then repeatedly concatenates the complete source during finalisation.
The historical frozen cache-hash assembler input is 47,301,846 bytes, so these
are sizeable buffers, not only tiny string churn. This is an old compatible
compiler assembly size, not a new current-candidate output-size measurement.

stdlib/os/os.meh Writefile also converts the complete immutable contents string
to a byte list, then constructs a new full remaining string for each WriteStr
call. On the usual complete first write that creates two additional payload
copies before issuing the syscall. It handles short writes and close/write
errors, so those behaviours must remain intact. A bounded experiment could send
the original string on the first write and materialise only remaining suffixes
if a short write actually occurs. Preserve empty-file truncation, arbitrary
bytes/NUL, permissions, write-error precedence, zero-progress rejection and close
errors. Keep the public API and runtime ABI unchanged. Check existing helpers
before choosing any new helper or test entrypoint. Current File.writeStr is one
write and does not guarantee complete writes; Appendfile is separate scope.

These are memory hypotheses: current CPU attribution for os.Writefile is only
0.0438%, so it is not a strong CPU target. The existing memory diagnostic retains
a kernel root peak first observed around 58 seconds, near finalisation/assembly,
but its monotonic samples lack an exact Unix-time anchor. Do not assert exact
phase attribution or heap-byte saving from that timing. The next separate
profile driver now includes both validated kernel peaks and periodic subtree
samples; use its actual measurements before selecting a memory experiment.

For tests, reuse ospkg's real-file truncation/readback cases. A temporary table
can extract old/new actual Writefile bodies into the same fixture with a small
fake OpenFile/WriteStr/close layer to force complete/partial/zero/error writes
and verify identical byte sequences, counts, flags, closure and error precedence.
Only add a permanent row for a currently missing behaviour. Prefer one direct
and one LLVM oracle build rather than many per-case executables. Do not weaken
error-path coverage just to remove allocations.

Potentially clearing sourcePieces after its final use is a separate compiler-
private lifetime experiment. Its actual RSS benefit depends on allocation size
classes and mmap release; do not claim the entire assembly byte size as a saving.
Public syntax.Node construction stays unchanged; AST metadata clearing still
needs unique-object/header counts, alias/phase proof and separate measurement.

Future amd64: the private identity index, no-copy predicates and avoiding large
assembly/file-output copies are architecture-independent candidates. Keep its
own operand/call/ownership lowering. Standalone ARM64 encoder/direct objects can
ultimately remove assembly materialisation, but that is a separate planned phase.
