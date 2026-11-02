#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=/tmp/meh-arm64-resume-20261020/bloat-review
work=$base/main-canonical-storage
fixture=$work/narrow-object-cost
out=$fixture/initial-seven-v2
[[ ( -f $work/wider/DONE || -f $work/checkpoint-audit/CHECKPOINT_AUDITED ) && ! -e $out ]] || { printf 'missing correctness audit or output already exists\n' >&2; exit 1; }
timeout_bin=$(command -v gtimeout || command -v timeout)
mkdir -p "$out/builds" "$out/runs"
cd "$root"
git rev-parse HEAD > "$out/revision"
git status --short > "$out/status-before"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LLVM_JOBS MEH_LLVM_SHARDS MEHPROCS MEH_MEMORY_STATS MEH_TRACE_PHASES MEH_PROFILE_OUTPUT MEH_LEAK
shasum -a 256 -c "$work/sources.sha256" > "$out/source-before-check"
shasum -a 256 -c "$work/wider/tools.sha256" > "$out/tools-before-check"
shasum -a 256 -c "$fixture/fixtures.sha256" > "$out/fixture-before-check"
shasum -a 256 "$0" "$timeout_bin" "$fixture/hardware.txt" "$base/main-relative-rpaths/selfhost/stages/third" "$work/selfhost/stages/third" > "$out/inputs.sha256"
uname -a > "$out/host"
cat "$fixture/hardware.txt" >> "$out/host"
pmset -g batt > "$out/power-before"
printf 'Serial retained-object cost comparison: generic CPU, balanced, neon direct lowering, full static libraries. One initial observation per configuration, then seven rotating warm samples of five fresh executions each. Filesystem caches retained; no physical cold-cache claim. No tracing, allocation counters, profiling or competing builds. RSS is the timed job report, separate from heap and process-tree residency. Confirm suspected regressions with fifteen paired samples before promotion.\n' > "$out/policy"
printf 'meh leak report: 0 object(s) never freed (0 bytes total)\n' > "$out/expected-leak.stderr"
for role in predecessor candidate llvm; do
	compiler=$work/selfhost/stages/third
	backend=
	if [[ $role == predecessor ]]; then compiler=$base/main-relative-rpaths/selfhost/stages/third; fi
	if [[ $role == llvm ]]; then backend=llvm; fi
	cell=$out/builds/$role
	mkdir -p "$cell"
	if ! MEH_BACKEND="$backend" MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$cell/cache" \
		"$timeout_bin" -k 5 180 "$compiler" build "$fixture/main.meh" --stdlib "$root/stdlib" --runtime full \
		--static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$cell/program" > "$cell/build.log" 2>&1; then
		cat "$cell/build.log" >&2; exit 1
	fi
	if ! MEH_LEAK=1 "$timeout_bin" -k 5 60 "$cell/program" > "$cell/stdout" 2> "$cell/stderr"; then
		cat "$cell/stdout" "$cell/stderr" >&2; exit 1
	fi
	cmp "$fixture/expected.stdout" "$cell/stdout"
	cmp "$out/expected-leak.stderr" "$cell/stderr"
	shasum -a 256 "$cell/program" >> "$out/programs.sha256"
done
cat > "$out/batch.sh" <<'BATCH'
#!/usr/bin/env bash
set -euo pipefail
for ((iteration=0; iteration<$2; iteration++)); do "$1"; done
BATCH
shasum -a 256 "$out/batch.sh" >> "$out/inputs.sha256"
printf 'state\tsample\trole\tbatches\twall_s\tuser_s\tsystem_s\treported_maxrss_bytes\n' > "$out/timings.tsv"
run() {
	local state=$1 sample=$2 role=$3 batches=$4 prefix
	prefix=$out/runs/$state-$sample-$role
	if ! /usr/bin/time -l -o "$prefix.resources" "$timeout_bin" -k 5 300 bash "$out/batch.sh" "$out/builds/$role/program" "$batches" > "$prefix.stdout" 2> "$prefix.stderr"; then
		cat "$prefix.stdout" "$prefix.stderr" >&2; return 1
	fi
	[[ ! -s $prefix.stderr ]] || { cat "$prefix.stderr" >&2; return 1; }
	: > "$prefix.expected"
	for ((iteration=0; iteration<batches; iteration++)); do cat "$fixture/expected.stdout" >> "$prefix.expected"; done
	cmp "$prefix.expected" "$prefix.stdout"
	awk -v state="$state" -v sample="$sample" -v role="$role" -v batches="$batches" '
		$2=="real" {wall=$1; user=$3; system_s=$5; timing++}
		$2=="maximum" && $3=="resident" {rss=$1; memory++}
		END {if(timing!=1 || memory!=1 || rss<=0)exit 1; printf "%s\t%d\t%s\t%d\t%s\t%s\t%s\t%s\n",state,sample,role,batches,wall,user,system_s,rss}
	' "$prefix.resources" >> "$out/timings.tsv"
}
for role in predecessor candidate llvm; do run initial 0 "$role" 1; done
for ((sample=1; sample<=7; sample++)); do
	case $(( (sample-1)%3 )) in
		0) roles=(predecessor candidate llvm) ;;
		1) roles=(candidate llvm predecessor) ;;
		2) roles=(llvm predecessor candidate) ;;
	esac
	for role in "${roles[@]}"; do run warm "$sample" "$role" 5; done
done
shasum -a 256 -c "$work/sources.sha256" > "$out/source-after-check"
shasum -a 256 -c "$work/wider/tools.sha256" > "$out/tools-after-check"
shasum -a 256 -c "$fixture/fixtures.sha256" > "$out/fixture-after-check"
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
shasum -a 256 -c "$out/programs.sha256" > "$out/programs-after-check"
pmset -g batt > "$out/power-after"
git status --short > "$out/status-after"
cmp "$out/status-before" "$out/status-after"
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]] || { printf 'benchmark revision changed\n' >&2; exit 1; }
printf 'Initial seven rotating retained-object cost samples complete, plus separate initial observations and exact stdout/leak/source/tool guards. Reported job RSS is not heap; inspect and confirm suspected regressions with fifteen paired samples. No automatic promotion.\n' > "$out/DONE"
