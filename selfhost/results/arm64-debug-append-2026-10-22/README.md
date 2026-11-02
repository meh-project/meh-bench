# Disabled debug-location append screen

The fresh profile attributed 0.895% root CPU to concatenating an empty debug
location into the current statement body. An isolated one-line candidate guards
that append with the existing debug-info flag. Main retains the predecessor.

| Three alternating warm pairs | Baseline | Candidate |
| --- | ---: | ---: |
| Median complete compiler wall seconds | 33.67 | 33.47 |
| Median user seconds | 30.17 | 29.97 |
| Median peak RSS bytes | 851,296,256 | 851,296,256 |
| Generated compiler bytes | 8,957,296 | 8,957,296 |

The 0.59% wall difference is below the preferred substantial-gain screen. Stop
here: three pairs do not establish a reliable small gain, and no promotion or
performance claim follows. Cold observations are separate (44.57/44.62 seconds).
Plain and DWARF-enabled assembly are each byte-identical to their predecessor;
all screen compiler outputs match after the documented wrapper-filename cache
normalisation. No new runner was added. Raw samples preserve every observation.

The experiment remains on `experiment/arm64-debug-append`, based on `5d6beffb`,
with its source patch and producer retained. It is separate from the subsequently
accepted freestanding mutable-global fix. Evidence includes source/tool/compiler
identities, full commands, assembly checks and output normalisation controls.
Completed cached build products can be retired after archive restoration checks.

Continue with the larger profiled frame-epilogue construction/removal lead.
Future amd64 should also avoid constructing disabled instrumentation; this
screen supplies no amd64 performance evidence.
