#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-scalar-stores"
date -u '+%Y-%m-%dT%H:%M:%SZ' > "$work/measurement-window.txt"
shasum -a 256 -c "$work/binaries.sha256" > "$work/binaries.before.log"
shasum -a 256 -c "$work/providers.sha256" > "$work/providers.before.log"
shasum -a 256 -c "$work/sources.sha256" > "$work/sources.before.log"
shasum -a 256 -c "$work/compilers.sha256" > "$work/compilers.before.log"
for set in first second; do
 ruby "$work/measure.rb" "$work/bin" control candidate "$work/$set" > "$work/$set.log"
 echo "completed $set"
done
shasum -a 256 -c "$work/binaries.sha256" > "$work/binaries.after.log"
shasum -a 256 -c "$work/providers.sha256" > "$work/providers.after.log"
shasum -a 256 -c "$work/sources.sha256" > "$work/sources.after.log"
shasum -a 256 -c "$work/compilers.sha256" > "$work/compilers.after.log"
date -u '+%Y-%m-%dT%H:%M:%SZ' >> "$work/measurement-window.txt"
