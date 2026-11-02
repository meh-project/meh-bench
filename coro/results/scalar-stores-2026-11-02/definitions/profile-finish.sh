#!/usr/bin/env bash
set -euo pipefail
work="$PWD/.bench-work/coro-scalar-stores"
bash "$work/profile.sh" > "$work/logs/profile.log" 2>&1
ruby "$work/profile-summary.rb" "$work" > "$work/profile-summary.tsv"
shasum -a 256 -c "$work/binaries.sha256" > "$work/binaries.profile-after.log"
shasum -a 256 -c "$work/providers.sha256" > "$work/providers.profile-after.log"
shasum -a 256 -c "$work/sources.sha256" > "$work/sources.profile-after.log"
shasum -a 256 -c "$work/compilers.sha256" > "$work/compilers.profile-after.log"
