#!/bin/bash
set -euo pipefail
out=/tmp/meh-decode-refresh-20261018
for kind in stream memory; do
 args=("$out/sample.gz"); if [[ $kind == memory ]]; then args+=("$out/memory.decoded"); fi
 "$out/$kind/profile" "${args[@]}" > "$out/$kind/profile.stdout" 2> "$out/$kind/profile.stderr" &
 target=$!
 set +e
 /usr/bin/sample "$target" 3 1 -mayDie -file "$out/$kind/sample.txt" > "$out/$kind/sample.log" 2>&1
 sample_status=$?
 wait "$target"
 programme_status=$?
 set -e
 cat "$out/$kind/sample.log"
 echo "$kind sample_status=$sample_status programme_status=$programme_status"
 [[ $sample_status == 0 && $programme_status == 0 ]] || exit 1
done
cmp "$out/sample.bin" "$out/memory.decoded"
