# Darwin ARM64 function atoms and temporary labels

The direct backend now emits `.subsections_via_symbols` and uses Mach-O
assembler-local `L` labels for branches inside functions. Previously, ordinary
`.L` labels produced thousands of false function starts, and the text section
could not be dead-stripped by function. Data labels and public entry points keep
their existing names. The direct backend cache revision advances to v2.

## Size evidence

A captured, fully static compiler link was repeated with the same assembly,
objects, libraries and linker arguments. Only the directive and internal text
labels were changed. These are compiler executable sizes, not shared-library
sizes or the final default dynamic distribution.

| Measurement | Original | Both changes |
| --- | ---: | ---: |
| Unstripped executable, bytes | 15,248,032 | 12,358,880 |
| Stripped executable, bytes | 11,700,432 | 11,597,152 |
| Text, bytes | 10,852,600 | 10,851,576 |
| Loaded section contents, bytes | 11,347,659 | 11,346,635 |
| Recorded function starts | 87,672 | 4,664 |
| Main object, bytes | 20,198,360 | 17,679,648 |

The stripped saving is 103,280 bytes (0.88%). Only 1,024 bytes are removed from
text; most of the saving is metadata. The unstripped saving is 2,889,152 bytes.
Temporary labels alone explain most of that reduction. Adding the subsection
directive alone fails assembly because conditional branches require local
labels. `binary-sizes.tsv` records each variant independently.

## Assembler observations

Seven alternating warm pairs assembled the preserved original and transformed
full compiler sources serially, with generic ARM64 and CRC enabled. Initial
observations are separate. No filesystem caches were flushed; no dependency
cache, phase tracing, other benchmark or validation build was active.

Median assembler wall time was 7.61 seconds originally and 7.59 seconds after the
change. Median paired change was -1.31%, with individual pairs ranging from
-4.39% to +2.23%. This small comparison does not establish a throughput gain.
Median assembler peak RSS fell from 296,452,096 to 278,970,368 bytes (5.90%).
Every variant reproduced its own object hash in all eight observations.

These are assembler process measurements, not compiler heap or programme RSS
measurements. No whole-compiler memory, runtime-performance or shared-library
size benefit is claimed. The controlled original compiler/runtime/LLVM baseline
remains in `../cpu-decode-confirmation-2026-10-19/`.

## Verification and identities

Source base: `ca9c4f20c400143e87e276c324083f55c52438e6`, plus the archived
compiler patch. The final candidate is
`279b717d848851241b6fccceb2323481d4f50cb093cba95559843f8c43ea73d8`.
The immediate predecessor, built with the same seed and flags, is
`f6eac459ed58e8bafc63b4e7cd9d1847a83bbb70c23542fc3ec17a2dae7183fd`.
The common seed is
`0ee5aebc5be7a155bbafbfe0352bca5f4bdec20c88cbca9534f78de4a76a00bb`.

The candidate passed the new direct/LLVM archive dead-stripping and branch truth
table control, record-library ABI, machine effects/allocation, frame pipeline,
allocation ABI, coroutine numeric/leaf/scratch/scope controls, LLDB debug checks,
UBSan, ASan, TSan and both direct and LLVM gzip differential controls. Separate
record/variant/union controls passed on both backends with matching output and
zero reported leaks. The TSan bridge test now inspects the int64 bridge actually
used by its fixture; the unused byte bridge can legitimately disappear.

Fresh-cache, fully static, generic ARM64 three-generation self-host verification
passed; generations two and three were byte-identical. Observed build times
were 110, 111 and 111 seconds; these are correctness-gate observations, not
paired throughput measurements. Before/after source manifests, compiler/tool
hashes and unchanged base HEAD were checked by the validation driver.

The archive retains failed attempts as well as successful resumptions. An
initial library fixture containing a variant exposed an existing entry-point
detection bug and was replaced with a record fixture; variants were then tested
as standalone programmes. A temporary gzip wrapper initially overrode a test's
custom stdlib; the wrapper was corrected to preserve explicit selections. The
compiler sources stayed unchanged across these harness repairs and the final
gate. Earlier nonlocal helper-label failures were fixed before this candidate
was built.

`evidence.tar.gz` includes the captured original assembly and link inputs,
comparison script, raw assembler observations, section/function-start reports,
final source patch, tests, validation logs, source and tool identities, and
self-host logs. It excludes executable binaries and build caches; their relevant
identities are recorded. `archive-files.txt` inventories the archive, whose
internal `SHA256SUMS` verifies its individual files.

Dynamic standard-library import correction remains a separate experimental
step. This change does not remove the previously identified duplicated stdlib
implementations from the default direct build.
