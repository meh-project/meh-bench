# Darwin/arm64 acceptance runner

Run `bash run.sh` from this directory for the complete serial acceptance sequence. The runner requires a Darwin/arm64 host, a current `mehc` (set `MEHC` to its path), and the LLVM tools used by the checks. It creates a private temporary directory for each invocation and preserves it on failure.

Use `bash run.sh --list` to see the checks in execution order, and `bash run.sh check_name [check_name ...]` to run selected checks. `bash run.sh --list-domains` lists the ordered groups. `bash run.sh --domain name` runs one group in its own process and temporary directory; run the domains in listed order for the complete sequence. Separate processes can be launched independently when their resource use permits. The runner itself executes serially.

Set `MEH_CHECKPOINT_FILE` to resume completed top-level checks. Domain runs append the domain name to that path, so separate domains have separate checkpoint files. The complete run and named-check invocations use the path as given. Set `MEH_RUN_BENCHMARKS=1` to opt in to performance sampling; benchmarks remain skipped by default.

Check definitions live in `runner/checks/`; ordered domain calls live in `runner/domains/`. Each listed check appears once in the domain sequence. Keep the order of the domain files and calls stable when changing coverage.

`clz_math.meh` is a separate diagnostic for bounded scalar inlining around a
64-bit leading-zero count. It performs eight million helper calls, checks an
independent checksum, and reports operation nanoseconds and process peak RSS.
Build it with the checkout compiler and full static runtime/stdlib. It is
outside the default performance suite; its result describes a CLZ-heavy
kernel rather than general programme or gzip speed.
