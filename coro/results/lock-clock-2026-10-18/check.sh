#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/lock-clock-2026-10-18
root=/Users/orb/src/meh
[[ ! -s $out/disabled.stdout && ! -s $out/disabled.stderr ]]
awk '$1=="MEHLOCKPROFILE" {if($2!=2)bad=1;h++}
 $1=="clock_source" {if($2!="CLOCK_MONOTONIC_RAW")bad=1;s++}
 $1=="clock_resolution_ns" {if($2<1)bad=1;r++}
 $1=="untracked_hook_calls" && $2!=0 {bad=1}
 $1=="clock_errors" && $2!=0 {bad=1}
 $1=="lock" {n++;for(i=3;i<=NF;i++){split($i,p,"=");v[p[1]]=p[2]}
 if(v["acquisitions"]!=40000 || v["wait_samples"]!=40000 || v["hold_samples"]!=40000)bad=1}
 END{exit(bad || h!=1 || s!=1 || r!=1 || n!=1)}' "$out/probe.stderr"
awk -v workload=accounting -v workers=4 -v rate=1 -f "$root/bench/coro/lock-summary.awk" "$out/probe.stderr" > "$out/probe.summary.tsv"
bash "$root/tests/bench/coro_lock_summary_test.sh" > "$out/parser-final.log" 2>&1
shasum -a 256 "$root/bench/coro/native/lock_probe.c" "$root/bench/coro/native/lock_probe_test.c" "$root/bench/coro/lock-summary.awk" "$root/bench/coro/lock-profile.sh" "$root/tests/bench/coro_lock_summary_test.sh" > "$out/sources.sha256"
clang --version > "$out/clang.version"
echo 'clock metadata, 40000 paired acquisitions, disabled silence and parser cases pass' > "$out/DONE"
