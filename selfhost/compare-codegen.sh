#!/usr/bin/env bash
_bench_checkout="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
. "$_bench_checkout/paths.sh"
ROOT=$MEH_COMPILER_ROOT
root=$MEH_COMPILER_ROOT
# Time complete self-builds with one builder and three output pipelines.
set -euo pipefail
if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
	echo "usage: $0 COMPILER NEW_OUTPUT_DIRECTORY [SAMPLES=7]" >&2
	exit 2
fi
compiler="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
out="$2"
samples="${3:-7}"
if [[ ! $samples =~ ^[1-9][0-9]*$ ]] || (( ${#samples} > 3 || samples > 100 )); then
	echo 'samples must be 1..100 without leading zeroes' >&2
	exit 2
fi
[ "$(uname -sm)" = "Darwin arm64" ]
[ -x "$compiler" ]
mkdir "$out"
out="$(cd "$out" && pwd)"
cp "$compiler" "$out/builder"
compiler="$out/builder"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_TRACE_PHASES
snapshot() {
	(cd "$ROOT"; rg --files mehc stdlib -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | while IFS= read -r file; do shasum -a 256 "$file"; done)
}
snapshot >"$out/sources.sha256"
git -C "$MEH_BENCH_ROOT" rev-parse HEAD >"$out/benchmark-revision"
git -C "$ROOT" rev-parse HEAD >"$out/revision"
git -C "$ROOT" status --short >"$out/worktree-status"
shasum -a 256 "$compiler" >"$out/builder.sha256"
"$compiler" version >"$out/builder.version"
uname -a >"$out/host"
sysctl -n machdep.cpu.brand_string >>"$out/host"
printf 'MEH_LLVM_PREFIX=%s\nMEH_LLVM_SHARDS=%s\nMEHPROCS=%s\nCC=%s\nCXX=%s\n' \
	"${MEH_LLVM_PREFIX:-}" "${MEH_LLVM_SHARDS:-}" "${MEHPROCS:-}" "${CC:-}" "${CXX:-}" >"$out/tool-environment"
printf 'state\tsample\tpipeline\twall_s\tuser_s\tsystem_s\tpeak_rss_bytes\texecutable_bytes\n' >"$out/samples.tsv"
build() {
	local state="$1" sample="$2" pipeline="$3" cache="$4" trace="${5:-0}"
	local backend= selector="$pipeline" prefix="$out/$state-$sample-$pipeline" executable="$out/$pipeline-mehc"
	if [ "$pipeline" = llvm ]; then backend=llvm; selector=; fi
	echo "$state $sample $pipeline: building"
	if ! MEH_BACKEND="$backend" MEH_ARM64_PIPELINE="$selector" MEH_CACHE_DIR="$cache" MEH_TRACE_PHASES="$trace" \
		/usr/bin/time -l -o "$prefix.resources" "$compiler" build "$ROOT/mehc" \
		--stdlib "$ROOT/stdlib" --runtime full --static-runtime --static-stdlib \
		-Obalanced --force -o "$executable" >"$prefix.log" 2>&1; then
		cat "$prefix.log" >&2
		return 1
	fi
	# Validation is outside the measured command.
	if ! "$executable" check "$MEH_BENCH_ROOT/darwin-arm64/performance/numeric_maps.meh" \
		--stdlib "$ROOT/stdlib" >"$prefix.validation" 2>&1; then
		cat "$prefix.validation" >&2
		return 1
	fi
	shasum -a 256 "$executable" >"$prefix.sha256"
	awk -v state="$state" -v sample="$sample" -v pipeline="$pipeline" \
		-v bytes="$(stat -f %z "$executable")" '
		$2 == "real" { wall=$1; user=$3; sys=$5; seen++ }
		$2 == "maximum" && $3 == "resident" { rss=$1; seen++ }
		END { if (seen != 2 || rss <= 0) exit 2;
			printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", state,sample,pipeline,wall,user,sys,rss,bytes }
	' "$prefix.resources" >>"$out/samples.tsv"
	if [ "$trace" = 1 ]; then
		awk -f "$MEH_BENCH_ROOT/selfhost/phase-summary.awk" "$prefix.log" >"$prefix.phases"
	fi
}
# Separate cold dependency preparations. Native pipelines later share a cache
# path, with pipeline-specific keys; LLVM keeps its backend-specific entries.
for pipeline in stack neon llvm; do
	build cold 1 "$pipeline" "$out/cache-$pipeline"
done
# Prime the exact cache path used below. Pipeline identities can change a
# dependency key, so warming neon's separate cold cache does not warm stack's.
for pipeline in stack neon llvm; do
	cache="$out/cache-stack"
	[ "$pipeline" != llvm ] || cache="$out/cache-llvm"
	build prepare 1 "$pipeline" "$cache"
done
pipelines=(stack neon llvm)
for ((sample=1; sample<=samples; sample++)); do
	for ((offset=0; offset<3; offset++)); do
		pipeline="${pipelines[$(((sample - 1 + offset) % 3))]}"
		cache="$out/cache-stack"
		[ "$pipeline" != llvm ] || cache="$out/cache-llvm"
		build warm "$sample" "$pipeline" "$cache"
	done
done
# Instrumented phase diagnostics are deliberately separate from ordinary timings.
for pipeline in stack neon llvm; do
	cache="$out/cache-stack"
	[ "$pipeline" != llvm ] || cache="$out/cache-llvm"
	build trace 1 "$pipeline" "$cache" 1
done
snapshot >"$out/sources-after.sha256"
cmp "$out/sources.sha256" "$out/sources-after.sha256"
awk 'BEGIN { FS=OFS="\t";
	print "fixture", "backend", "sample", "batch_count", "status", "wall_s_per_run", "user_s_per_run", "system_s_per_run", "maxrss_bytes" }
	$1 == "warm" { print "compiler", $3, $2, 1, 0, $4, $5, $6, $7 }
' "$out/samples.tsv" >"$out/warm-timings.tsv"
awk -v samples="$samples" -v batches=1 -v fixtures=compiler -v backends='stack neon llvm' \
	-f "$MEH_BENCH_ROOT/darwin-arm64/performance/medians.awk" "$out/warm-timings.tsv" >"$out/medians.tsv"
echo "comparison complete: $out"
