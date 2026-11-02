#!/bin/bash
set -euo pipefail
out=/tmp/meh-gzip-insert-range-20261018
"$out/profile" /tmp/meh-compression-audit/text.input "$out/profile.gz" > "$out/profile.stdout" 2> "$out/profile.stderr" &
target=$!
set +e
/usr/bin/sample "$target" 3 1 -mayDie -file "$out/profile.sample.txt" > "$out/sample.log" 2>&1
sample_status=$?
wait "$target"
programme_status=$?
set -e
cat "$out/sample.log"
[[ $sample_status == 0 && $programme_status == 0 ]]
