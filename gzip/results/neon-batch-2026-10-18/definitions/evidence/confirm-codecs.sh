#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-neon-batch-20261018
INPUT_FILTER='mixed.input|source.input|text.input|periodic-3.input' ROUNDS=75 RESULT=codec-confirmed ruby "$out/codec-measure.rb" > "$out/codec-confirmed.log" 2>&1
