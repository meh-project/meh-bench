#!/bin/bash
set -euo pipefail
out=/tmp/meh-inflate-lookups-20261018
audit=/tmp/meh-stream-audit-20261018
ROUNDS=75 ruby "$audit/measure.rb" > "$audit/confirmed.log"
ROUNDS=15 ruby "$audit/compare.rb" > "$audit/comparison.log"
ruby "$audit/report.rb"
CANDIDATE=production-final RESULT=production-confirmed ROUNDS=75 ruby "$out/measure.rb" > "$out/production-confirmed.log"
BASELINE=coroutine-baseline CANDIDATE=coroutine-final COROUTINE=1 WORKERS=1 RESULT=coroutine-confirmed ROUNDS=75 ruby "$out/measure.rb" > "$out/coroutine-confirmed.log"
RESULT=compress-confirmed ROUNDS=75 ruby "$out/compress-measure.rb" > "$out/compress-confirmed.log"
for result in production-confirmed coroutine-confirmed compress-confirmed; do
 RESULT="$result" ROUNDS=75 ruby "$out/report.rb"
done
