#!/usr/bin/env bash
set -euo pipefail
base=/tmp/meh-arm64-resume-20261019/llvm-job-limit
profile=$base/profile-default
out=$base/llc-fixtures
[[ ! -e $out && -s $profile/compiler.pid ]]
mkdir "$out"
compiler_pid=$(cat "$profile/compiler.pid")
[[ $compiler_pid =~ ^[1-9][0-9]*$ ]]
printf '%s\n' "$compiler_pid" > "$out/compiler.pid"
shasum -a 256 "$0" "$profile/builder" > "$out/capture-tools.sha256"
printf 'fixture capture during diagnostic default-concurrency run, outside future timings; copy immutable bitcode after partition completion; argv recorded from an owned llc child; no source or live profiler mutations; first run has this extra file-copy/ps observation overhead and is not a throughput observation\n' > "$out/policy"
while ! rg -q '^MEH_PHASE BEGIN .* llc$' "$profile/build.stderr"; do
 if ! kill -0 "$compiler_pid" 2>/dev/null; then printf 'compiler exited before llc fixture capture\n' >&2; exit 1; fi
 sleep 0.1
done
workspace=
for parent in "${TMPDIR:-/tmp}" /tmp; do
 for directory in "$parent"/mehc-build-"$compiler_pid"-*; do
  if [[ -d $directory ]]; then
   if [[ -n $workspace && $workspace != "$directory" ]]; then printf 'ambiguous workspace\n' >&2; exit 1; fi
   workspace=$directory
  fi
 done
done
[[ -n $workspace ]]
printf '%s\n' "$workspace" > "$out/workspace"
mkdir "$out/bitcode"
for file in "$workspace/"*.bc; do
 [[ -f $file ]]
 cp "$file" "$out/bitcode/"
 shasum -a 256 "$file" >> "$out/originals.sha256"
done
# Only inspect children already recorded in this compiler's own subtree.
for attempt in {1..50}; do
 pids=$(awk -F '\t' '$5 ~ /(^|\/)llc$/ {pid[$2]=1} END {for (p in pid) print p}' "$profile/processes.tsv")
 for child in $pids; do
  command=$(ps -ww -p "$child" -o command= 2>/dev/null || true)
  if [[ $command == */llc\ * && $command == *"$workspace/"*.bc* ]]; then
   printf '%s\n' "$command" > "$out/llc-command.txt"
   break 2
  fi
 done
 sleep 0.02
done
[[ -s $out/llc-command.txt ]]
shasum -a 256 "$out/bitcode/"*.bc > "$out/fixtures.sha256"
shasum -a 256 -c "$out/originals.sha256" > "$out/original-check"
shasum -a 256 -c "$out/fixtures.sha256" > "$out/copy-check"
shasum -a 256 -c "$out/capture-tools.sha256" > "$out/tool-check"
printf 'bitcode fixtures copied and source/copy/tool identities checked; validate argv/partition inventory before reuse\n' > "$out/CAPTURED"
