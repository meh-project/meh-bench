#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review/main-canonical-storage
prepared=$base/narrow-object-cost/initial-seven-v3
out=$base/narrow-object-cost/confirmation-fifteen
[[ -f $prepared/DONE && ! -e $out ]] || exit 1
mkdir -p "$out/runs" "$out/programme-rss"
cd "$root"
shasum -a 256 -c "$prepared/inputs.sha256" > "$out/input-before-check"
shasum -a 256 -c "$prepared/programs.sha256" > "$out/programmes-before-check"
shasum -a 256 -c "$base/sources.sha256" > "$out/source-before-check"
shasum -a 256 "$0" > "$out/driver.sha256"
pmset -g batt > "$out/power-before"
printf 'Reuse the exact previously validated source/compiled binaries and batch runner; no compilation. Fifteen alternating direct predecessor/candidate pairs, fifty fresh executions per timed batch to reduce timer quantisation. Static balanced/generic/neon inputs unchanged. No leak tracking, counters, process sampling or competing jobs. Time-l job RSS retained separately from three later direct-executable programme RSS observations. Original initial/cold-like observations remain excluded. RSS is not heap byte volume.\n' > "$out/policy"
printf 'sample\trole\tbatch_count\twall_s\tuser_s\tsystem_s\tjob_rss_bytes\n' > "$out/timings.tsv"
for ((sample=1; sample<=15; sample++)); do
	roles=(predecessor candidate)
	if ((sample%2==0)); then roles=(candidate predecessor); fi
	for role in "${roles[@]}"; do
		prefix=$out/runs/$sample-$role
		if ! /usr/bin/time -l -o "$prefix.resources" gtimeout -k 5 300 bash "$prepared/batch.sh" "$prepared/builds/$role/program" 50 > "$prefix.stdout" 2> "$prefix.stderr"; then
			cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1
		fi
		[[ ! -s $prefix.stderr ]] || { cat "$prefix.stderr" >&2; exit 1; }
		awk 'BEGIN {for(i=0;i<50;i++)print "249996160"}' > "$prefix.expected"
		cmp "$prefix.expected" "$prefix.stdout"
		awk -v sample="$sample" -v role="$role" '$2=="real" {wall=$1;user=$3;system_s=$5;t++} $2=="maximum" && $3=="resident" {rss=$1;r++} END {if(t!=1||r!=1||rss<=0)exit 1;printf "%d\t%s\t50\t%s\t%s\t%s\t%s\n",sample,role,wall,user,system_s,rss}' "$prefix.resources" >> "$out/timings.tsv"
	done
done
# Separate direct child observations: this source creates no subprocesses.
# Kernel rusage therefore describes the programme, rather than the batch shell.
for role in predecessor candidate llvm; do
	prefix=$out/programme-rss/$role
	if ! /usr/bin/time -l -o "$prefix.resources" "$prepared/builds/$role/program" > "$prefix.stdout" 2> "$prefix.stderr"; then
		cat "$prefix.stdout" "$prefix.stderr" >&2; exit 1
	fi
	cmp "$base/narrow-object-cost/expected.stdout" "$prefix.stdout"
	[[ ! -s $prefix.stderr ]] || { cat "$prefix.stderr" >&2; exit 1; }
done
shasum -a 256 -c "$prepared/inputs.sha256" > "$out/input-after-check"
shasum -a 256 -c "$prepared/programs.sha256" > "$out/programmes-after-check"
shasum -a 256 -c "$base/sources.sha256" > "$out/source-after-check"
shasum -a 256 -c "$out/driver.sha256" > "$out/driver-after-check"
pmset -g batt > "$out/power-after"
printf 'Fifteen alternating paired batches and separate direct-executable RSS observations passed exact output, destructor-count and input/source/binary/driver guards. Review costs before acceptance.\n' > "$out/DONE"
