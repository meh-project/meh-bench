#!/usr/bin/env bash
set -euo pipefail
base=/Users/orb/src/meh/.bench-work/evidence/arm64-fresh-concat
out=$base/capacity-small-joined
[[ -f $out/BUILT && ! -e $out/DONE ]] || exit 1
shasum -a 256 "$base/capacity-small-joined-probe.sh" "$out/baseline" "$out/candidate" /usr/bin/time > "$out/probe-inputs.sha256"
unset MEH_LEAK MEH_MEMORY_STATS MEH_PROFILE MEH_TRACE_PHASES MEH_CORO_STATS
export MEHPROCS=1
printf 'sample\trole\tpeak_rss_bytes\n' > "$out/rss.tsv"
for ((sample=1; sample<=15; sample++)); do
 roles=(baseline candidate)
 if ((sample%2==0)); then roles=(candidate baseline); fi
 for role in "${roles[@]}"; do
  prefix=$out/$sample-$role
  gtimeout -k 5 30 /usr/bin/time -l -o "$prefix.resources" "$out/$role" > "$prefix.stdout" 2> "$prefix.stderr"
  cmp "$out/$role.stdout" "$prefix.stdout"
  [[ ! -s $prefix.stderr ]] || exit 1
  awk -v sample="$sample" -v role="$role" '$2=="maximum" && $3=="resident" {print sample "\t" role "\t" $1; count++} END {if(count!=1)exit 1}' "$prefix.resources" >> "$out/rss.tsv"
 done
done
for role in baseline candidate; do
 MEH_MEMORY_STATS=1 gtimeout -k 5 30 "$out/$role" > "$out/$role.stats.stdout" 2> "$out/$role.stats.stderr"
 cmp "$out/$role.stdout" "$out/$role.stats.stdout"
 rg -q '^meh memory stats: raw_allocs=' "$out/$role.stats.stderr"
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/closing-build-inputs"
shasum -a 256 -c "$out/probe-inputs.sha256" > "$out/probe-inputs-after"
touch "$out/DONE"
