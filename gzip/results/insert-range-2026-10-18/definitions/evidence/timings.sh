#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-range-20261018
ROUNDS=75 RESULT=confirmed ruby "$out/measure.rb" > "$out/confirmed.log" 2>&1
INPUT_FILTER='random.input|xargs.1|periodic-3.input' ROUNDS=75 RESULT=control ruby "$out/control.rb" > "$out/control.log" 2>&1
ROUNDS=15 ruby "$out/comparison/measure.rb" > "$out/comparison/measure.log" 2>&1
ruby "$out/report.rb" > "$out/report.txt"
echo 'paired, control and competition timings completed'
