# Constant-shift instruction selection trial

Not retained. Immediate shifts improve a numerical coroutine kernel and long-
match gzip workloads, but introduce small, repeatable gzip slowdowns on other
inputs. This fails the requirement to keep gains without repeatable losses.
The production compiler and codec sources are restored to `8bfa3e12`.

## Candidate and correctness

The private compiler selects AArch64 immediate `lsl`, `lsr` and `asr` for counts
0–63. Zero shifts still evaluate their left operand exactly once. Recognition
also accepts bounded groups and full-width integer casts around a literal;
callable names shadowing casts, narrowing casts and unsupported counts use the
existing path. UBSan keeps the original lowering. No runtime, ABI, scheduler or
codec source changes are part of the experiment.

The archived regression checks 2,816 independent fixed-width reference cases,
all valid counts, signed/unsigned edge values, operand effects, shadowed casts,
nested casts, narrowing conversions and dynamic shifts. Stack, locals, NEON
and LLVM executions pass with zero managed leaks. Object checks verify the
three immediate forms and dynamic, callable and UBSan fallbacks. The final
third-generation compiler passes this regression and the existing coroutine
scalar-inlining regression. The gzip differential suite also passes its quick-
match, match-length, insertion, Huffman, malformed-stream and bounds checks.

A three-generation native build reaches a normalised second/third fixpoint:
`c2b15d06bf990bdadf6de39d2b431bc172cd6e1460ed2ed661d46e50331d768e`.
Third-generation SHA-256:
`6787ad33ab2d0747a3771b17b2aca0833665436ec60ddbe66028540a65376d3c`.
Baseline is the retained verified compiler:
`6776fa11db8e33a5e05f6e7110850ac35553182cbd7558b8c0afa9e20196267a`.
Both compile identical current library and fixture sources at `-O2`, with the
NEON pipeline and full static runtime/library. Builds use isolated caches.

## Gzip results

On Apple M1 Max, fifteen rotating repeats cover all 22 inputs. Confirmation
uses 75 repeats, five times the pilot count, with a third label executing the
exact baseline binary. Each cohort has two warm-ups per input/label. All runs
retain identical compressed bytes; first warm-ups decode to the input. Source,
compiler, input and executable guards pass before and after measurements.

Selected confirmation medians, milliseconds:

| Input | Baseline | Candidate | Time change |
| --- | ---: | ---: | ---: |
| Mixed | 43.574 | 42.774 | -1.84% |
| Repeated text | 54.042 | 52.950 | -2.02% |
| Period one | 54.497 | 53.169 | -2.44% |
| Period seven | 54.362 | 53.001 | -2.50% |
| `haru-to-shura` | 12.248 | 12.290 | +0.34% |
| `tsuki-ni-hoeru` | 8.367 | 8.420 | +0.63% |
| `alice29.txt` | 12.162 | 12.242 | +0.66% |
| `asyoulik.txt` | 11.293 | 11.354 | +0.54% |
| `lcet10.txt` | 29.632 | 29.924 | +0.99% |
| `ptt5` | 15.544 | 15.751 | +1.33% |

The paired median slowdown intervals for the two poetry files are
[+0.24%, +0.56%] and [+0.42%, +0.81%] against baseline, and
[+0.20%, +0.42%] and [+0.24%, +0.75%] against its identical-file control.
This establishes losses despite the useful long-match gains. Paired tables
retain every input and both controls. Intervals bootstrap per-round percentage
changes 10,000 times with seed 20261018; they describe this cohort, not every
machine or workload. The cause of the small slowdowns remains unresolved.

## Coroutine results

A private integer-mixing fixture runs four explicitly joined tasks, each with
two million uint64 mixing iterations and three constant right shifts per step.
An independent arbitrary-precision model computes the four expected states;
native baseline/candidate and LLVM checks pass. This measures numerical work
inside coroutines, rather than scheduler throughput.

Fifteen rotating repeats per configured worker count, with two warm-ups and
the same baseline/candidate/identical-file-control labels, give:

| Workers | Baseline (ms) | Candidate (ms) | Time reduction | Median RSS, both (KiB) |
| --- | ---: | ---: | ---: | ---: |
| 1 | 64.332 | 49.651 | 22.82% | 1,760 |
| 2 | 48.272 | 37.251 | 22.83% | 1,792 |
| 4 | 48.058 | 37.173 | 22.65% | 1,824 |
| 10 | 48.359 | 37.209 | 23.06% | 1,952 |

The numerical gain survives comparison with both baseline labels. Its control
intervals span zero. Existing scalar-leaf, spawnwarm and pingpong cases also
run at 1/2/4/10 workers. Their full distributions are retained; no scheduler
gain is claimed. For example, spawnwarm's two-worker candidate is 16.97%
faster by median, but its paired interval against the identical-file control
spans zero. At ten workers the two baseline labels themselves differ by 4.81%.
These scheduler observations do not establish an instruction-selection gain.
Configured worker counts do not imply that more than four numerical tasks run.

## Other validation and evidence

All nine general performance fixtures validate their expected outputs in
LLVM, baseline-direct and candidate-direct builds. Eight have unchanged static
instruction counts; the syntax fixture has sixteen fewer instructions. Their
instruction-section hashes differ, so binary identity is not asserted. General
timings were skipped once the gzip acceptance failure was established.

The initial reference fixture had signed-return/unsigned-count type errors;
correcting its types produced the passing regression above. An initial general
build completed successfully but its timing wrapper could not read macOS
counters in the sandbox. The permission-enabled run validates all 27 builds.
Both failures and successful reruns are retained in the archive.

TSVs retain 990 pilot gzip samples, 4,950 confirmation gzip samples and 720
coroutine samples, plus their warm-ups in the drivers' protocol. No samples
are discarded. `evidence.tar.gz` contains the candidate module, backend patch,
regression, reference generator, fixtures, scripts, build/check logs, manifests,
object disassembly and general validation records. It excludes binaries and
caches. Scripts retain original temporary paths. No installed tools, versions
or tags changed. The experiment is preserved for future compiler work, while
decompression profiling takes priority following the user's current comparison.
