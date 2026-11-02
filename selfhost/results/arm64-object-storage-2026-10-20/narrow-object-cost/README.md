# Retained narrow-object cost

The canonical storage checkpoint has a confirmed workload-specific regression.
This additional diagnostic retains 500,000 objects with four `uint8` fields;
the existing ownership workload uses `int64` and releases batches of sixteen.
It fills that measurement gap without adding a permanent test entrypoint.

| Measurement | Predecessor direct | Candidate direct | Candidate LLVM |
| --- | ---: | ---: | ---: |
| Median seconds per execution, fifteen pairs | 0.0272 | 0.0292 | Not paired |
| Separate direct-executable maximum RSS, bytes | 21,626,880 | 37,634,048 | 37,912,576 |

The median paired slowdown is **6.62%**, with a seeded paired-bootstrap 95%
interval of **5.76–7.35%**. RSS increases by **16,007,168 bytes (74.02%)**.
These are programme costs, not compiler memory or heap-byte measurements.
The layout remains a working checkpoint; correctness gates do not resolve
this performance trade-off. No performance acceptance is claimed.

## Cohort and verification

`measure.sh` records seven rotating samples of predecessor direct, candidate
direct and matching LLVM output, with five fresh programme executions per
sample. Initial observations are separate; no physical cold-cache claim is
made. `initial-seven-v3/` contains the successful raw run and identities.

`confirm.sh` reuses those exact hash-validated binaries without recompilation
for fifteen alternating predecessor/candidate pairs, fifty fresh executions
per timed batch. Dividing batch elapsed time by fifty reduces timer
quantisation. `confirmation-fifteen/timings.tsv` retains the batch timings;
`paired-input.tsv` contains seconds per execution. Every execution checks the
checksum and destruction of all 500,000 objects, exits successfully and emits
exactly `249996160` with empty stderr. Later direct-executable `time -l`
observations measure programme RSS separately from the batch wrapper.

The producer compilers are the preserved main relative-rpath third generation
and canonical-storage third generation. Both use static runtime and stdlib,
balanced optimisation and generic ARM64; direct lowering uses neon. LLVM uses
the candidate producer. Runs are serial on an Apple M1 Max with 32 GiB RAM;
hardware, power observations, flags, tool/source/compiler/binary hashes and
closing checks are retained. No tracing, counters or leak instrumentation is
enabled during timing. This additional case does not replace the thirteen
planned workloads, compiler-build pairs or original baseline comparisons.

## Reproduce the summary

From this directory:

```sh
ruby summarise-pairs.rb compiler confirmation-fifteen/paired-input.tsv 15
```

The existing summariser's two-column compiler schema is reused solely for
paired statistics. Its first output label is `compiler`; the archived
`paired-summary.tsv` changes that label to `retained_narrow_objects`.
The measurements are programme runtime. The seed is 20261019 with 10,000
bootstrap draws. Raw output is retained as `paired-summary-schema.tsv`.
Original drivers preserve absolute paths and existing-output guards; adapting
paths and choosing fresh output directories is necessary for another run.
Executables and caches are omitted from this text archive; their hashes remain.

## Earlier attempts

`initial-seven/` failed before compilation because sandboxed hardware metadata
access was denied. `initial-seven-v2/` used an earlier fixture without the
application destructor counter: leak tracking timed out on the predecessor,
and a separate sandboxed resource probe could not read `kern.clockrate`.
Their original drivers, inputs, errors and statuses are preserved. Neither
attempt is accepted performance evidence or a candidate regression. The
successful run uses the destructor counter and authorised resource access.
The fifteen-pair confirmation and direct RSS observations completed all their
recorded source, input, binary and driver guards.
