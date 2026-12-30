#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Validate paired runtime fixtures, then collect bounded repeated timings.
set -euo pipefail

usage() {
	cat <<'USAGE'
Usage:
  performance/run.sh prepare COMPILER OUT [BASELINE_COMPILER]
  performance/run.sh measure OUT [samples=7] [batches=5]
  performance/run.sh compile OUT [samples=7] [cache=warm|cold]
  performance/run.sh --help

Prepare compiles and validates sibling .meh/.expected pairs on LLVM and
Darwin/arm64, optionally adding baseline direct output. Measure rotates the
execution order by sample and writes raw records plus strict medians.
Use a new empty OUT for every prepare/measurement set.
MEH_PERF_FIXTURES selects a space-separated subset during prepare.
USAGE
}
fail() { printf 'performance parity: %s\n' "$*" >&2; exit 1; }

[[ $# -gt 0 ]] || { usage >&2; exit 2; }
case $1 in
	-h|--help) usage; exit 0 ;;
	prepare)
		[[ $# == 3 || $# == 4 ]] || { usage >&2; exit 2; }
		mode=prepare; compiler=$2; output_arg=$3; baseline=${4:-}
		;;
	measure)
		[[ $# -ge 2 && $# -le 4 ]] || { usage >&2; exit 2; }
		mode=measure; output_arg=$2; samples=${3:-7}; batches=${4:-5}
		[[ $samples =~ ^[1-9][0-9]*$ && $batches =~ ^[1-9][0-9]*$ ]] || fail 'samples and batches must be positive integers without leading zeroes'
		(( ${#samples} <= 3 && ${#batches} <= 2 )) || fail 'samples/batches exceed allowed bounds'
		(( samples <= 100 && batches <= 20 && samples * batches <= 500 )) || fail 'samples/batches exceed allowed bounds'
		;;
	compile)
		[[ $# -ge 2 && $# -le 4 ]] || { usage >&2; exit 2; }
		mode=compile; output_arg=$2; samples=${3:-7}; cache_mode=${4:-warm}
		[[ $samples =~ ^[1-9][0-9]*$ && ${#samples} -le 3 ]] || fail 'invalid sample count'
		(( samples <= 100 )) || fail 'sample count exceeds allowed bound'
		[[ $cache_mode == warm || $cache_mode == cold ]] || fail 'cache must be warm or cold'
		[[ ${MEH_PERF_SAMPLE_RSS:-0} == 0 || ${MEH_PERF_SAMPLE_RSS:-0} == 1 ]] || fail 'MEH_PERF_SAMPLE_RSS must be 0 or 1'
		;;
	*) usage >&2; exit 2 ;;
esac

case "$(uname -s):$(uname -m)" in Darwin:arm64|Darwin:aarch64) ;; *) fail 'requires Darwin/arm64' ;; esac
timeout_bin=$(command -v gtimeout || command -v timeout || true)
time_bin=/usr/bin/time
date_bin=$(command -v gdate || true)
[[ -n $timeout_bin ]] || fail 'gtimeout or timeout is required'
[[ -n $date_bin ]] || fail 'gdate is required for nanosecond wall timing'
[[ -x $time_bin ]] || fail '/usr/bin/time is required'
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
stdlib="$root/stdlib"
resolve_binary_tool() {
	local tool="$1" fallback="$2"
	if [[ -n ${MEH_LLVM_PREFIX:-} && -x "$MEH_LLVM_PREFIX/bin/$tool" ]]; then
		printf '%s\n' "$MEH_LLVM_PREFIX/bin/$tool"
		return 0
	fi
	if command -v "$tool" >/dev/null 2>&1; then
		command -v "$tool"
		return 0
	fi
	if command -v "$fallback" >/dev/null 2>&1; then
		command -v "$fallback"
		return 0
	fi
	xcrun --find "$fallback" 2>/dev/null || fail "$tool or $fallback is required"
}
objdump=$(resolve_binary_tool llvm-objdump objdump)
size_tool=$(resolve_binary_tool llvm-size size)
available_fixtures=(hot_loop float_math string_scan interface_dispatch numeric_arrays numeric_maps numeric_calls parse_records syntax_tool register_pressure width_branches aggregate_calls ownership_allocations)
# Preserve the fixture set of existing prepared measurements without this file.
fixtures=(hot_loop float_math string_scan interface_dispatch numeric_arrays numeric_maps parse_records syntax_tool)
validate_fixtures() {
	local fixture known allowed previous=' '
	(( ${#fixtures[@]} > 0 )) || fail 'fixture selection is empty'
	for fixture in "${fixtures[@]}"; do
		allowed=no
		for known in "${available_fixtures[@]}"; do [[ $fixture != "$known" ]] || allowed=yes; done
		[[ $allowed == yes ]] || fail "unknown fixture: $fixture"
		[[ $previous != *" $fixture "* ]] || fail "duplicate fixture: $fixture"
		previous+="$fixture "
	done
}
if [[ $mode == prepare ]]; then
	fixtures=("${available_fixtures[@]}")
	if [[ -n ${MEH_PERF_FIXTURES:-} ]]; then
		[[ $MEH_PERF_FIXTURES != *$'\n'* ]] || fail 'fixture selection must be one line'
		read -r -a fixtures <<< "$MEH_PERF_FIXTURES"
	fi
	validate_fixtures
fi
backends=(llvm darwin-arm64)

canonical_out() {
	mkdir -p "$1"
	CDPATH= cd -- "$1" && pwd
}
out=$(canonical_out "$output_arg")

# Keep embedded source/cache paths identical while preserving separate contents.
begin_fixture_build() {
	local store="$1"
	[[ ! -e $out/build-cache && ! -L $out/build-cache && ! -e $out/build-program && ! -L $out/build-program ]] || fail 'active build paths already exist; preserve failed build before retrying'
	mv "$store" "$out/build-cache"
}
finish_fixture_build() {
	local store="$1" destination="$2"
	[[ -d $out/build-cache && -x $out/build-program ]] || fail 'build did not produce executable; preserving active build paths'
	[[ ! -e $store && ! -L $store && ! -e $destination && ! -L $destination ]] || fail 'build storage destination already exists'
	mv "$out/build-cache" "$store"
	mv "$out/build-program" "$destination"
}

if [[ $mode == prepare ]]; then
	case $compiler in /*) ;; *) compiler="$PWD/$compiler" ;; esac
	[[ -x $compiler ]] || fail "compiler is not executable: $compiler"
	[[ -d $stdlib ]] || fail "stdlib not found: $stdlib"
	[[ -z $(find "$out" -mindepth 1 -maxdepth 1 -print -quit) ]] || fail "prepare output directory must be empty: $out"
	compiler=$(CDPATH= cd -- "$(dirname -- "$compiler")" && pwd)/$(basename -- "$compiler")
	mkdir -p "$out/builds" "$out/caches" "$out/inputs" "$out/compilers"
	cp "$compiler" "$out/compilers/candidate"
	compiler="$out/compilers/candidate"
	if [[ -n $baseline ]]; then
		[[ -x $baseline ]] || fail "baseline compiler is not executable: $baseline"
		cp "$baseline" "$out/compilers/baseline"
		backends+=(baseline-direct)
	fi
	printf '%s\n' "${backends[@]}" > "$out/backends.txt"
	printf '%s\n' "${fixtures[@]}" > "$out/fixtures.txt"
	candidate_cpu=${MEH_PERF_CPU:-generic}
	baseline_cpu=${MEH_PERF_BASELINE_CPU:-generic}
	printf 'backend\tcpu\nllvm\t%s\ndarwin-arm64\t%s\n' "$candidate_cpu" "$candidate_cpu" > "$out/cpus.tsv"
	if [[ -n $baseline ]]; then printf 'baseline-direct\t%s\n' "$baseline_cpu" >> "$out/cpus.tsv"; fi
	{
		uname -a
		sysctl -n machdep.cpu.brand_string hw.memsize hw.ncpu
		printf 'cache: separate fixture/configuration contents; fixed active cache and output paths\n'
		printf 'flags: --runtime full --static-runtime --static-stdlib -O balanced --force\n'
		printf 'runtime clock and thermal state: not sampled; record externally for hardware comparisons\n'
	} > "$out/host.txt"
	candidate_pipeline=${MEH_PERF_CANDIDATE_PIPELINE:-${MEH_ARM64_PIPELINE:-}}
	baseline_pipeline=${MEH_PERF_BASELINE_PIPELINE:-}
	printf 'backend\tpipeline\nllvm\tdefault\ndarwin-arm64\t%s\n' "${candidate_pipeline:-default}" > "$out/pipelines.tsv"
	if [[ -n $baseline ]]; then printf 'baseline-direct\t%s\n' "${baseline_pipeline:-default}" >> "$out/pipelines.tsv"; fi
	git -C "$MEH_BENCH_ROOT" rev-parse HEAD > "$out/benchmark-revision.txt"
	git -C "$root" rev-parse HEAD > "$out/source-revision.txt"
	git -C "$root" status --short --untracked-files=all > "$out/source-status.txt"
	git -C "$root" diff HEAD -- mehc stdlib > "$out/source.patch"
	shasum -a 256 "$out/source.patch" | awk '{print $1}' > "$out/source-patch.sha256"
	# Include new compiler modules, which git diff cannot represent until added.
	(
		cd "$root"
		git ls-files -z --cached --others --exclude-standard -- mehc stdlib |
			while IFS= read -r -d '' path; do shasum -a 256 "$path"; done
	) > "$out/source-files.sha256"
	printf '%s\n' "$stdlib" > "$out/stdlib-path.txt"
	printf '%s\n' "$compiler" > "$out/compiler-path.txt"
	set +e
	"$timeout_bin" -k 5 30 "$compiler" --version > "$out/compiler-version.txt" 2> "$out/compiler-version.stderr"
	version_status=$?
	set -e
	printf '%s\n' "$version_status" > "$out/compiler-version.status"
	(( version_status == 0 )) && [[ -s $out/compiler-version.txt ]] || fail 'compiler --version failed'
	shasum -a 256 "$compiler" > "$out/compiler.sha256"
	if [[ -n $baseline ]]; then
		shasum -a 256 "$out/compilers/baseline" >> "$out/compiler.sha256"
		"$out/compilers/baseline" --version > "$out/baseline-version.txt"
	fi
	: > "$out/fixtures.sha256"
	shasum -a 256 "$MEH_BENCH_ROOT/paths.sh" "$script_dir/run.sh" "$script_dir/medians.awk" "$MEH_BENCH_ROOT/selfhost/phase-summary.awk" >> "$out/fixtures.sha256"
	: > "$out/prepared-inputs.sha256"
	for record in fixtures.txt backends.txt cpus.tsv pipelines.tsv host.txt; do
		shasum -a 256 "$out/$record" >> "$out/prepared-inputs.sha256"
	done
	: > "$out/programs.sha256"
	for fixture in "${fixtures[@]}"; do
		for suffix in meh expected; do
			source_file="$script_dir/$fixture.$suffix"
			prepared_file="$out/inputs/$fixture.$suffix"
			[[ -f $source_file ]] || fail "missing fixture file: $source_file"
			cp "$source_file" "$prepared_file"
			shasum -a 256 "$source_file" >> "$out/fixtures.sha256"
			shasum -a 256 "$prepared_file" >> "$out/prepared-inputs.sha256"
		done
	done
	printf 'fixture\tbackend\tbuild_status\trun_status\tbinary_bytes\tstdout_match\tstderr_empty\n' > "$out/prepare.tsv"
	printf 'fixture\tbackend\tinstructions\tmemory_instructions\tsp_memory_instructions\tcalls\n' > "$out/assembly.tsv"
	for fixture in "${fixtures[@]}"; do
		source="$out/inputs/$fixture.meh"
		expected="$out/inputs/$fixture.expected"
		for backend in "${backends[@]}"; do
			builder=$compiler; selector=; pipeline=$candidate_pipeline
			cpu=$candidate_cpu
			if [[ $backend == llvm ]]; then selector=llvm; pipeline=; fi
			if [[ $backend == baseline-direct ]]; then builder="$out/compilers/baseline"; pipeline=$baseline_pipeline; cpu=$baseline_cpu; fi
			cpu_flags=(--force)
			# Omit the default for compatibility with preserved pre-CPU compilers.
			if [[ $cpu != generic ]]; then cpu_flags+=("--cpu=$cpu"); fi
			work="$out/builds/$fixture/$backend"
			cache="$out/caches/$fixture/$backend"
			mkdir -p "$work" "$cache"
			begin_fixture_build "$cache"
			executable="$out/build-program"
			set +e
			MEH_BACKEND=$selector MEH_ARM64_PIPELINE=$pipeline MEH_TRACE_PHASES=1 MEH_CACHE_DIR="$out/build-cache" \
				"$timeout_bin" -k 10 180 "$time_bin" -l "$builder" build "$source" -o "$executable" \
				--stdlib "$stdlib" --runtime full --static-runtime --static-stdlib \
				-O balanced "${cpu_flags[@]}" > "$work/build.stdout" 2> "$work/build.stderr"
			build_status=$?
			set -e
			printf '%s\n' "$build_status" > "$work/build.status"
			if (( build_status != 0 )) || [[ ! -x $executable ]]; then
				printf 'build failed: %s/%s (status %s); see %s\n' "$fixture" "$backend" "$build_status" "$work" >&2
				exit 1
			fi
			finish_fixture_build "$cache" "$work/program"
			executable="$work/program"
			set +e
			"$timeout_bin" -k 5 30 "$executable" > "$work/stdout" 2> "$work/stderr"
			run_status=$?
			set -e
			printf '%s\n' "$run_status" > "$work/run.status"
			cmp -s "$expected" "$work/stdout" && stdout_match=yes || stdout_match=no
			[[ ! -s $work/stderr ]] && stderr_empty=yes || stderr_empty=no
			bytes=$(/usr/bin/stat -f %z "$executable" 2>/dev/null || stat -c %s "$executable")
			printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$fixture" "$backend" "$build_status" \
				"$run_status" "$bytes" "$stdout_match" "$stderr_empty" >> "$out/prepare.tsv"
			shasum -a 256 "$executable" >> "$out/programs.sha256"
			if (( run_status != 0 )) || [[ $stdout_match != yes || $stderr_empty != yes ]]; then
				printf 'paired validation failed: %s/%s; see %s\n' "$fixture" "$backend" "$work" >&2
				exit 1
			fi
			"$objdump" -d --no-show-raw-insn "$executable" > "$work/disassembly.txt"
			"$size_tool" -A "$executable" > "$work/sections.txt"
			awk -v format=numeric -f "$MEH_BENCH_ROOT/selfhost/phase-summary.awk" "$work/build.stderr" > "$work/phases.tsv"
			awk -v fixture="$fixture" -v backend="$backend" '
				$1 ~ /^[[:xdigit:]]+:$/ {
					instructions++
					if ($2 ~ /^(ld|st)/) {
						memory++
						if (index($0, "[sp")) stack++
					}
					if ($2 == "bl" || $2 == "blr") calls++
				}
				END { printf "%s\t%s\t%d\t%d\t%d\t%d\n", fixture, backend, instructions, memory, stack, calls }
			' "$work/disassembly.txt" >> "$out/assembly.tsv"
		done
	done
	printf 'ready\t%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" > "$out/READY"
	printf 'prepared %d fixtures in %d configurations; artifacts: %s\n' "${#fixtures[@]}" "${#backends[@]}" "$out"
	exit 0
fi

[[ -f $out/READY && -f $out/prepare.tsv ]] || fail "no successful prepare record in $out"
if [[ -f $out/fixtures.txt ]]; then
	fixtures=()
	while IFS= read -r fixture; do fixtures+=("$fixture"); done < "$out/fixtures.txt"
fi
validate_fixtures
backends=()
while IFS= read -r backend; do
	case $backend in llvm|darwin-arm64|baseline-direct) backends+=("$backend") ;; *) fail 'invalid prepared backend' ;; esac
done < "$out/backends.txt"
[[ ${backends[*]} == 'llvm darwin-arm64' || ${backends[*]} == 'llvm darwin-arm64 baseline-direct' ]] || fail 'invalid prepared backend sequence'
if [[ $mode == measure ]]; then
	[[ ! -e $out/measure ]] || fail "measure output already exists; use a fresh OUT: $out/measure"
else
	[[ ! -e $out/compile-$cache_mode ]] || fail 'compilation output already exists'
fi
compiler=$(cat "$out/compiler-path.txt")
[[ -x $compiler ]] || fail "prepared compiler is missing: $compiler"
[[ $(git -C "$MEH_BENCH_ROOT" rev-parse HEAD) == "$(cat "$out/benchmark-revision.txt")" ]] || fail 'benchmark revision changed after prepare'
[[ $(git -C "$root" rev-parse HEAD) == "$(cat "$out/source-revision.txt")" ]] || fail 'repository revision changed after prepare'
git -C "$root" status --short --untracked-files=all > "$out/source-status.current"
cmp -s "$out/source-status.txt" "$out/source-status.current" || fail 'repository working tree changed after prepare'
git -C "$root" diff HEAD -- mehc stdlib > "$out/source.patch.current"
current_patch_sha=$(shasum -a 256 "$out/source.patch.current" | awk '{print $1}')
[[ $current_patch_sha == "$(cat "$out/source-patch.sha256")" ]] || fail 'compiler/stdlib source diff changed after prepare'
(cd "$root" && shasum -a 256 -c "$out/source-files.sha256" >/dev/null) || fail 'compiler/stdlib source contents changed after prepare'
shasum -a 256 -c "$out/compiler.sha256" >/dev/null || fail 'compiler binary changed after prepare'
shasum -a 256 -c "$out/fixtures.sha256" >/dev/null || fail 'fixture sources or expected output changed after prepare'
shasum -a 256 -c "$out/prepared-inputs.sha256" >/dev/null || fail 'prepared fixture snapshot changed after prepare'
shasum -a 256 -c "$out/programs.sha256" >/dev/null || fail 'prepared executables changed after prepare'

if [[ $mode == compile ]]; then
	if [[ ${MEH_PERF_SAMPLE_RSS:-0} == 1 ]]; then
		ps -axo pid=,ppid=,rss= >/dev/null || fail 'RSS profiling requires process-table access'
	fi
	compile_dir="$out/compile-$cache_mode"
	mkdir "$compile_dir"
	printf 'fixture\tbackend\tsample\tcache\twall_ns\tsampled_compiler_rss_bytes\tsampled_tree_rss_bytes\n' > "$compile_dir/timings.tsv"
	for fixture in "${fixtures[@]}"; do
		for ((sample = 1; sample <= samples; sample++)); do
			for ((b = 0; b < ${#backends[@]}; b++)); do
				backend=${backends[(b + sample - 1) % ${#backends[@]}]}
				builder=$compiler; selector=
				if [[ $backend == llvm ]]; then selector=llvm; fi
				if [[ $backend == baseline-direct ]]; then builder="$out/compilers/baseline"; fi
				pipeline=$(awk -F '\t' -v b="$backend" '$1 == b { print $2 }' "$out/pipelines.tsv")
				[[ $pipeline != default ]] || pipeline=
				cpu=$(awk -F '\t' -v b="$backend" '$1 == b { print $2 }' "$out/cpus.tsv")
				[[ -n $cpu ]] || fail 'prepared CPU record missing'
				cpu_flags=(--force)
				if [[ $cpu != generic ]]; then cpu_flags+=("--cpu=$cpu"); fi
				cell="$compile_dir/$fixture/$backend/sample-$sample"
				cache="$out/caches/$fixture/$backend"
				if [[ $cache_mode == cold ]]; then cache="$cell/cache"; fi
				mkdir -p "$cell" "$cache"
				begin_fixture_build "$cache"
				started_ns=$("$date_bin" +%s%N)
				MEH_BACKEND=$selector MEH_ARM64_PIPELINE=$pipeline MEH_TRACE_PHASES=1 MEH_CACHE_DIR="$out/build-cache" \
					"$time_bin" -l /bin/sh -c 'printf "%s\n" "$$" > "$1"; shift; exec "$@"' \
					compile "$cell/compiler.pid" "$builder" build "$out/inputs/$fixture.meh" \
					--stdlib "$stdlib" --runtime full --static-runtime --static-stdlib \
					-O balanced "${cpu_flags[@]}" -o "$out/build-program" > "$cell/stdout" 2> "$cell/stderr" & timer_pid=$!
				compiler_peak=0; tree_peak=0
				# Memory sampling is opt-in profiling: keep it out of ordinary timing.
				if [[ ${MEH_PERF_SAMPLE_RSS:-0} == 1 ]]; then
					while kill -0 "$timer_pid" 2>/dev/null; do
						if [[ -s $cell/compiler.pid ]]; then
							compiler_pid=$(cat "$cell/compiler.pid")
							memory=$(ps -axo pid=,ppid=,rss= | awk -v root="$compiler_pid" '
								{ parent[$1]=$2; rss[$1]=$3*1024 }
								function total(pid, sum, child) {
									sum=rss[pid]; for (child in parent) if (parent[child] == pid) sum+=total(child)
									return sum
								}
								END { print rss[root]+0, total(root)+0 }')
							read -r compiler_rss tree_rss <<< "$memory"
							if (( compiler_rss > compiler_peak )); then compiler_peak=$compiler_rss; fi
							if (( tree_rss > tree_peak )); then tree_peak=$tree_rss; fi
						fi
						sleep 0.02
					done
				fi
				if ! wait "$timer_pid"; then cat "$cell/stderr" >&2; fail "compilation failed: $fixture/$backend"; fi
				finished_ns=$("$date_bin" +%s%N)
				finish_fixture_build "$cache" "$cell/program"
				if ! "$timeout_bin" -k 5 30 "$cell/program" > "$cell/run.stdout" 2> "$cell/run.stderr"; then
					cat "$cell/run.stderr" >&2; fail "compiled programme failed: $fixture/$backend"
				fi
				cmp -s "$cell/run.stdout" "$out/inputs/$fixture.expected" || fail 'compiled programme output mismatch'
				[[ ! -s $cell/run.stderr ]] || fail 'compiled programme stderr was not empty'
				if [[ ${MEH_PERF_SAMPLE_RSS:-0} != 1 ]]; then compiler_peak=unavailable; tree_peak=unavailable; fi
				if [[ ${MEH_PERF_SAMPLE_RSS:-0} == 1 && $compiler_peak == 0 ]]; then fail 'compiler RSS was not sampled'; fi
				printf '%s\t%s\t%d\t%s\t%d\t%s\t%s\n' "$fixture" "$backend" "$sample" "$cache_mode" \
					"$((finished_ns - started_ns))" "$compiler_peak" "$tree_peak" >> "$compile_dir/timings.tsv"
				awk -v format=numeric -f "$MEH_BENCH_ROOT/selfhost/phase-summary.awk" "$cell/stderr" > "$cell/phases.tsv"
			done
		done
	done
	printf 'complete\tsamples=%d\tcache=%s\trss_sampling=%s\n' "$samples" "$cache_mode" "${MEH_PERF_SAMPLE_RSS:-0}" > "$compile_dir/COMPLETE"
	cat "$compile_dir/timings.tsv"
	exit 0
fi
mkdir -p "$out/measure"
measure_dir="$out/measure"
printf 'fixture\tbackend\tsample\tbatch_count\tstatus\twall_s_per_run\tuser_s_per_run\tsystem_s_per_run\tmaxrss_bytes\n' > "$measure_dir/timings.tsv"

parse_time() {
	awk '
		NF >= 6 && $2 == "real" && $4 == "user" && $6 == "sys" { wall=$1; user=$3; sys_s=$5 }
		NF == 5 && $2 == "maximum" && $3 == "resident" && $4 == "set" && $5 == "size" { rss=$1 }
		END {
			number="^[0-9]+([.][0-9]+)?$"; integer="^[0-9]+$"
			if (wall !~ number || user !~ number || sys_s !~ number || rss !~ integer) {
				print "invalid or incomplete BSD time -l output" > "/dev/stderr"; exit 1
			}
			printf "%s\t%s\t%s\t%s\n", wall, user, sys_s, rss
		}
	' "$1"
}

for fixture in "${fixtures[@]}"; do
	for ((sample = 1; sample <= samples; sample++)); do
		order=()
		for ((b = 0; b < ${#backends[@]}; b++)); do
			order+=("${backends[(b + sample - 1) % ${#backends[@]}]}")
		done
		for backend in "${order[@]}"; do
			work="$out/builds/$fixture/$backend"
			cell="$measure_dir/$fixture/$backend/sample-$sample"
			mkdir -p "$cell"
			expected="$out/inputs/$fixture.expected"
			: > "$cell/expected-batch"
			for ((batch = 1; batch <= batches; batch++)); do cat "$expected" >> "$cell/expected-batch"; done
			started_ns=$("$date_bin" +%s%N)
			set +e
			"$timeout_bin" -k 5 30 "$time_bin" -l /bin/sh -c '
				executable=$1; stdout_file=$2; stderr_file=$3; status_file=$4; batch_count=$5
				i=1
				while [ "$i" -le "$batch_count" ]; do
					"$executable" >> "$stdout_file" 2>> "$stderr_file"
					child_status=$?
					printf "%s\n" "$child_status" >> "$status_file"
					if [ "$child_status" -ne 0 ]; then exit "$child_status"; fi
					i=$((i + 1))
				done
			' runtime-batch "$work/program" "$cell/stdout" "$cell/stderr" "$cell/child-statuses" "$batches" \
				> "$cell/batch.stdout" 2> "$cell/time.log"
			batch_status=$?
			set -e
			finished_ns=$("$date_bin" +%s%N)
			elapsed_ns=$((finished_ns - started_ns))
			(( elapsed_ns > 0 )) || fail 'wall clock did not advance during sample'
			printf '%s\n' "$elapsed_ns" > "$cell/wall-ns"
			printf '%s\n' "$batch_status" > "$cell/status"
			if (( batch_status != 0 )) ||
				! awk -v n="$batches" 'NR > n || $0 != 0 { bad=1 } END { if (NR != n || bad) exit 1 }' "$cell/child-statuses"; then
				printf 'batch execution failed: %s/%s sample %d (batch status %d); see %s\n' \
					"$fixture" "$backend" "$sample" "$batch_status" "$cell" >&2
				exit 1
			fi
			cmp -s "$cell/expected-batch" "$cell/stdout" || fail "batch stdout mismatch: $fixture/$backend sample $sample"
			[[ ! -s $cell/stderr ]] || fail "batch stderr was not empty: $fixture/$backend sample $sample"
			fields=$(parse_time "$cell/time.log") || fail "could not parse BSD time output: $cell/time.log"
			IFS=$'\t' read -r wall user sys_s rss <<< "$fields"
			wall=$(awk -v ns="$elapsed_ns" 'BEGIN { printf "%.9f", ns/1000000000 }')
			averages=$(awk -v count="$batches" -v wall="$wall" -v user="$user" -v sys_s="$sys_s" \
				'BEGIN { printf "%.6f\t%.6f\t%.6f", wall/count, user/count, sys_s/count }')
			IFS=$'\t' read -r avg_wall avg_user avg_sys <<< "$averages"
			printf '%s\t%s\t%d\t%d\t%d\t%s\t%s\t%s\t%s\n' "$fixture" "$backend" \
				"$sample" "$batches" "$batch_status" "$avg_wall" "$avg_user" "$avg_sys" "$rss" >> "$measure_dir/timings.tsv"
		done
	done
done

awk -v samples="$samples" -v batches="$batches" -v fixtures="${fixtures[*]}" -v backends="${backends[*]}" -f "$script_dir/medians.awk" \
	"$measure_dir/timings.tsv" > "$measure_dir/medians.tsv"
printf 'fixture\tbackend\tsamples\tbatch_count\tmedian_wall_s_per_run\tmedian_user_s_per_run\tmedian_system_s_per_run\tmedian_maxrss_bytes\n' \
	| cat - "$measure_dir/medians.tsv" > "$measure_dir/medians.with-header.tsv"
mv "$measure_dir/medians.with-header.tsv" "$measure_dir/medians.tsv"
printf 'complete\tsamples=%d\tbatches=%d\n' "$samples" "$batches" > "$measure_dir/COMPLETE"
cat "$measure_dir/medians.tsv"
