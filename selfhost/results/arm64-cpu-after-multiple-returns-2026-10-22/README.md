# Fresh CPU profile after multiple-result accumulation

Profile main `39b90b6f` using the accepted static normal-runtime, symbol-bearing,
balanced generic/neon producer, SHA-256
`8178c9c4adef274488329a319dc30f70a4a771481d58d0e2649177ad12bb0b43`.
Complete compiler/library/scripts content matches the validated source. The
workload is a full-runtime static compiler build with one worker/shard, its own
warmed dependency cache and a fixed output pathname. This is a CPU diagnostic;
throughput and resource evidence remains in the accepted accumulator report.

Fresh native recurrence checksum, 2:1 hot/caller attribution, idle/cold exclusion
and ten reader controls pass. Warm and profiled outputs match byte for byte,
the result passes its frontend check, and closing source/tool/producer/revision/
status guards pass. Coverage is 24,070 Running samples / 24.070 seconds; missing
backtraces account for 22 ms (0.0914%). Reader/tools are authenticated against the
previous complete archive before reuse.

| Inclusive CPU cost | Root sample weight |
| --- | ---: |
| Analyser | 21.64% |
| Expression type queries | 11.16% |
| Local allocation wrapper | 10.09% |
| Tokeniser | 9.24% |
| Stack-value forwarding | 8.17% |
| String concatenation | 7.47% |
| Function instruction facts | 5.01% |
| Frame-size analysis | 3.87% |
| Scanner byte matching | 3.49% |
| Variable cloning | 2.84% |
| Class-field indexing | 2.39% |
| Declared-type resolution | 0.12% |

Weights overlap and are not predicted savings. Concatenation self weight is
5.24% versus 6.41% in the preceding profile; the old 1.25% direct concatenation
edge beneath `io.ReadAmount` disappears. This is mechanism evidence, not another
throughput measurement. Allocation/free and retain/release remain prominent;
heap bytes and allocation counts are still unmeasured.

Class-field lookup is the next bounded experiment. Its linear loop repeatedly
compares field names, particularly while deciding whether a member call names a
callable field: 1.80% root weight comes through that path. String comparison
immediately below the helper accounts for 0.94%. This is a promising query-cache
lead with unchanged generated-program output as a requirement; see `next-step.md`.

Audit distinguishes immutable field names/order from mutable field types and
layout. `FieldInfo.name` is set by its constructor; descriptor field lists are
populated in analyser/IR declaration collection. ARM64 copies the completed
analyser registry and has no descriptor-field append/replacement/name writes.
Its other `.fields` assignment belongs to machine instructions, not StructInfo.
Both lookup callers resolve descriptors through `arm64ClassInfo`; the callable
field path reads the current `info.fields[index].typ` afterwards. Shared layout,
weak-field and union helpers must be included in the final alias audit before
caching is enabled. Standalone states need the original live behaviour.

Another lead is appending to a provably owned concatenation temporary, following
existing LLVM lowering while preserving evaluation order and cleanup. It can
change programme size/capacity costs and requires a separate experiment. Keep it
behind the simpler index-only memo for now. Ordered instruction facts remain
possible but their direct map-lookup edge is only 0.78%; do not treat all 5.01%
decoding as removable. Do not repeat marginal scanner, REV, MADD or field-widening
trials unchanged. Clone-list resets retain their small measured upper bound.

The complete 422-file archive passed independent full extraction, size/SHA,
complete inventory and closing-original checks. Only its dependency cache and
identical warm-output copy were retired; native recordings, XML, tools, producer
and output remain working. Restore listed paths before historical replay.
The previous complete CPU payload was 67,162,526 bytes; this identical bounded
workload uses an initial 125 MB reserve and 60 MB before each export under the
unchanged 3,000,000,000-byte ceiling. No permanent tests are added.

Future amd64 can share stable field-position metadata while reading mutable
types/layout afresh, and can consume proven owned string temporaries with its
own lowering and ABI proofs. No amd64 performance claim or ABI change is made.
