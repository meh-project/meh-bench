#!/usr/bin/env bash
set -euo pipefail
case "$(uname -s):$(uname -m)" in Darwin:arm64|Darwin:aarch64) ;; *) exit 0 ;; esac
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MEH_COMPILER_ROOT=${MEH_COMPILER_ROOT:-$root/../meh}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/meh-performance-fixtures.XXXXXX")
tmp=$(CDPATH= cd -- "$tmp" && pwd)
cleanup() {
	local rc=$?
	if (( rc == 0 )); then rm -rf "$tmp"; else printf 'preserving performance-control artifacts: %s\n' "$tmp" >&2; fi
}
trap cleanup EXIT
runner="$root/darwin-arm64/performance/run.sh"
for invalid in unknown duplicate empty multiline; do
	case $invalid in
		unknown) selection='hot_loop unknown'; expected='unknown fixture: unknown' ;;
		duplicate) selection='numeric_calls hot_loop numeric_calls'; expected='duplicate fixture: numeric_calls' ;;
		empty) selection='   '; expected='fixture selection is empty' ;;
		multiline) selection=$'numeric_calls\nunknown'; expected='fixture selection must be one line' ;;
	esac
	if MEH_PERF_FIXTURES="$selection" bash "$runner" prepare /nonexistent-mehc "$tmp/out" \
		> "$tmp/$invalid.stdout" 2> "$tmp/$invalid.stderr"; then
		printf 'error: accepted %s fixture selection\n' "$invalid" >&2
		exit 1
	fi
	rg -q -F "$expected" "$tmp/$invalid.stderr"
	[[ ! -e $tmp/out ]]
done
printf 'performance fixture selection: invalid sets rejected before preparation\n'

# Exercise the real runner in a tiny private repository, without compiler builds.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
fixture_root="$tmp/tree with spaces"
mkdir -p "$fixture_root/benchmarks/darwin-arm64/performance" "$fixture_root/benchmarks/selfhost" "$fixture_root/scripts" "$fixture_root/mehc" "$fixture_root/stdlib" "$tmp/tools/bin" "$tmp/bin"
cp "$runner" "$root/darwin-arm64/performance/medians.awk" "$root/darwin-arm64/performance/hot_loop.meh" "$root/darwin-arm64/performance/hot_loop.expected" "$fixture_root/benchmarks/darwin-arm64/performance/"
cp "$root/selfhost/phase-summary.awk" "$fixture_root/benchmarks/selfhost/"
cp "$MEH_COMPILER_ROOT/scripts/llvm-tool.sh" "$fixture_root/scripts/"
printf 'fn main() int64 { ret 0 }\n' > "$fixture_root/mehc/main.meh"
printf '@mod fixture\n' > "$fixture_root/stdlib/fixture.meh"
git -C "$fixture_root" -c init.defaultBranch=main init -q
cp "$root/paths.sh" "$fixture_root/benchmarks/"
git -C "$fixture_root" add .
git -C "$fixture_root" -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm fixture
cat > "$tmp/tools/bin/llvm-objdump" <<'TOOL'
#!/bin/sh
if [ "${1:-}" = --version ]; then printf 'LLVM fixture tool\n'; exit 0; fi
case ${0##*/} in
 llvm-objdump) printf '1000: ret\n' ;;
 llvm-size) printf '__text 4 4096\n' ;;
esac
TOOL
cp "$tmp/tools/bin/llvm-objdump" "$tmp/tools/bin/llvm-size"
printf '#!/bin/sh\nprintf "fixture host\\n"\n' > "$tmp/bin/sysctl"
cat > "$tmp/compiler" <<'COMPILER'
#!/usr/bin/env bash
set -euo pipefail
if [[ ${1:-} == --version ]]; then printf 'fixture compiler\n'; exit 0; fi
[[ ${1:-} == build ]] || exit 2
source_file=$2
shift 2
destination=
while (( $# )); do
 if [[ $1 == -o ]]; then destination=$2; shift 2; else shift; fi
done
[[ -n $destination && -d ${MEH_CACHE_DIR:?} ]] || exit 3
role="${0##*/}:${MEH_BACKEND:-direct}"
previous=0
if [[ -f $MEH_CACHE_DIR/state ]]; then
 IFS=$'\t' read -r owner previous < "$MEH_CACHE_DIR/state"
 [[ $owner == "$role" ]] || { printf 'mixed role cache\n' >&2; exit 4; }
fi
printf '%s\t%s\t%s\t%s\n' "$role" "$previous" "$MEH_CACHE_DIR" "$destination" >> "${MEH_TEST_BUILD_TRACE:?}"
printf '%s\t%s\n' "$role" "$((previous + 1))" > "$MEH_CACHE_DIR/state"
[[ ${MEH_TEST_FAIL_BUILD:-0} == 0 ]] || exit 19
{
 printf '#!/usr/bin/env bash\n'
 printf '# cache=%s output=%s\n' "$MEH_CACHE_DIR" "$destination"
 printf 'cat %q\n' "${source_file%.meh}.expected"
} > "$destination"
chmod +x "$destination"
printf 'MEH_PHASE BEGIN 1ms fixture source-load\nMEH_PHASE END 2ms 1ms ok fixture source-load\n' >&2
COMPILER
chmod +x "$tmp/compiler" "$tmp/tools/bin/llvm-objdump" "$tmp/tools/bin/llvm-size" "$tmp/bin/sysctl"
export MEH_LLVM_PREFIX="$tmp/tools" PATH="$tmp/bin:$PATH" MEH_TEST_BUILD_TRACE="$tmp/build-calls.tsv" MEH_PERF_SAMPLE_RSS=0
export MEH_BENCH_ROOT="$fixture_root/benchmarks" MEH_COMPILER_ROOT="$fixture_root"
fixture_runner="$fixture_root/benchmarks/darwin-arm64/performance/run.sh"
out="$tmp/paired"
MEH_PERF_FIXTURES=hot_loop bash "$fixture_runner" prepare "$tmp/compiler" "$out" "$tmp/compiler" > "$tmp/prepare.log" 2>&1
# A stale active image must fail before executing a builder or moving its cache.
printf 'keep collision\n' > "$out/build-program"
if bash "$fixture_runner" compile "$out" 1 warm > "$tmp/collision.log" 2>&1; then
 printf 'error: accepted a stale active image\n' >&2; exit 1
fi
rg -q -F 'active build paths already exist' "$tmp/collision.log"
[[ $(cat "$out/build-program") == 'keep collision' && $(wc -l < "$tmp/build-calls.tsv") -eq 3 ]]
mv "$out/compile-warm" "$tmp/collision-attempt"
rm "$out/build-program"
for mode in warm cold; do
 bash "$fixture_runner" compile "$out" 1 "$mode" > "$tmp/$mode.log" 2>&1
 [[ -f $out/compile-$mode/COMPLETE ]]
 [[ ! -e $out/build-cache && ! -e $out/build-program ]]
done
awk -F '\t' -v cache="$out/build-cache" -v image="$out/build-program" '
 $3!=cache || $4!=image {bad=1}
 NR<=3 && $2!=0 {bad=1}
 NR>3 && NR<=6 && $2!=1 {bad=1}
 NR>6 && $2!=0 {bad=1}
 {roles[$1]++}
 END {if(NR!=9)exit 1; for(r in roles){n++;if(roles[r]!=3)bad=1} if(n!=3)bad=1; exit bad}
' "$tmp/build-calls.tsv"
first="$out/builds/hot_loop/llvm/program"
for image in "$out/builds/hot_loop/"*/program "$out/compile-warm/hot_loop/"*/sample-1/program "$out/compile-cold/hot_loop/"*/sample-1/program; do
 cmp "$first" "$image"
done
for row in llvm:candidate:llvm darwin-arm64:candidate:direct baseline-direct:baseline:direct; do
 backend=${row%%:*}; owner=${row#*:}
 IFS=$'\t' read -r actual count < "$out/caches/hot_loop/$backend/state"
 [[ $actual == "$owner" && $count == 2 ]]
 IFS=$'\t' read -r actual count < "$out/compile-cold/hot_loop/$backend/sample-1/cache/state"
 [[ $actual == "$owner" && $count == 1 ]]
done
if MEH_PERF_FIXTURES=hot_loop MEH_TEST_FAIL_BUILD=1 MEH_TEST_BUILD_TRACE="$tmp/failed-calls.tsv" bash "$fixture_runner" prepare "$tmp/compiler" "$tmp/failed" > "$tmp/failure.log" 2>&1; then
 printf 'error: accepted a failed build\n' >&2; exit 1
fi
[[ ! -e $tmp/failed/READY && -s $tmp/failed/build-cache/state ]]
rg -q -F 'status 19' "$tmp/failure.log"
printf 'performance preparation: fixed paths, isolated warm/cold contents, identical images and preserved failures pass\n'
