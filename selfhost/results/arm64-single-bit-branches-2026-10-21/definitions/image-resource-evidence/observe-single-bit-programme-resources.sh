#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261020/bloat-review/single-bit-branches
prepared=$work/programmes
out=$work/programme-resources
[[ -f $work/PROGRAMMES_MEASURED && -f $work/RUNTIME_CONFIRMED && ! -e $out ]] || { printf 'completed ordinary runtime cohorts required, or resource output already exists\n' >&2; exit 1; }
mkdir "$out"
cd "$root"
unset MEH_BACKEND MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK MEH_CORO_STATS
timeout_bin=$(command -v gtimeout || command -v timeout)
git rev-parse HEAD > "$out/root-revision"
git status --short > "$out/root-status-before"
shasum -a 256 "$0" "$timeout_bin" /usr/bin/time > "$out/tools.sha256"
check_inputs() {
	local phase=$1 manifest
	for manifest in compiler fixtures prepared-inputs programs source-files; do
		shasum -a 256 -c "$prepared/$manifest.sha256" > "$out/$manifest-$phase-check"
	done
}
check_inputs before
printf 'fixture\tbackend\tstatus\tobservation_wall_s\tuser_s\tsystem_s\treported_programme_maxrss_bytes\n' > "$out/summary.tsv"
while IFS= read -r fixture; do
	for backend in baseline-direct darwin-arm64 llvm; do
		cell=$out/$fixture/$backend
		mkdir -p "$cell"
		if "$timeout_bin" -k 5 30 /usr/bin/time -l -o "$cell/resources" "$prepared/builds/$fixture/$backend/program" > "$cell/stdout" 2> "$cell/stderr"; then result=0; else result=$?; fi
		printf '%s\n' "$result" > "$cell/status"
		if [[ $result != 0 ]] || ! cmp -s "$prepared/inputs/$fixture.expected" "$cell/stdout" || [[ -s $cell/stderr ]]; then
			cat "$cell/stdout" "$cell/stderr" >&2
			printf 'programme resource observation failed: %s/%s status %s\n' "$fixture" "$backend" "$result" >&2
			exit 1
		fi
		awk -v fixture="$fixture" -v backend="$backend" '
			$2=="real" {wall=$1; user=$3; system_s=$5; seen++}
			$2=="maximum" && $3=="resident" {rss=$1; seen++}
			END {if(seen!=2 || rss<=0 || wall<0)exit 1; printf "%s\t%s\t0\t%s\t%s\t%s\t%s\n",fixture,backend,wall,user,system_s,rss}
		' "$cell/resources" >> "$out/summary.tsv"
	done
done < "$prepared/fixtures.txt"
[[ $(wc -l < "$out/summary.tsv") -eq 40 ]] || { printf 'incomplete programme resource matrix\n' >&2; exit 1; }
check_inputs after
shasum -a 256 -c "$out/tools.sha256" > "$out/tools-after-check"
git status --short > "$out/root-status-after"
cmp "$out/root-status-before" "$out/root-status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/root-revision")" ]] || { printf 'revision changed during resource observations\n' >&2; exit 1; }
printf 'One separate diagnostic observation per39 prepared images; no compiler invocation. Timeout surrounds time-l; programme is the immediate measured child, with no shell batch wrapper. Retain raw status/output/resources. BSD job peak RSS is separate from sampled root/tree compiler RSS, exact heap bytes, allocation volume and live stack depth. These single observations and rounded wall times are not throughput samples or proof of a memory gain. Original measured cohorts remain separate.\n' > "$out/policy"
printf 'All39 standalone programme resource observations, semantic checks and closing source/producer/fixture/programme/tool/revision identities pass.\n' > "$out/DONE"
