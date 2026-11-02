#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
work=/tmp/meh-arm64-resume-20261020/test-inventory/gzip-consolidated
compiler=/tmp/meh-arm64-resume-20261020/bloat-review/main-canonical-storage/selfhost/stages/third
[[ ! -e $work/run.log ]] || exit 1
cd "$root"
shasum -a 256 tests/gzip/gzip_differential_test.sh "$work/compiler.sh" "$compiler" > "$work/inputs.sha256"
unset MEH MEH_BACKEND MEH_TRACE_PHASES MEH_MEMORY_STATS MEH_LEAK MEH_PROFILE_OUTPUT
export MEH_VALIDATION_COMPILER=$compiler MEH_GZIP_BUILD_CALLS=$work/build-calls.tsv MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$work/cache
for invalid in unknown 'native native' 'selected llvm'; do
	set +e
	MEH_GZIP_CORE_BACKENDS="$invalid" sh tests/gzip/gzip_differential_test.sh "$work/compiler.sh" > "$work/invalid.stdout" 2> "$work/invalid.stderr"
	status=$?
	set -e
	if [[ $status != 2 || -e $work/build-calls.tsv ]]; then cat "$work/invalid.stderr" >&2; exit 1; fi
	printf '%s\t%s\n' "$invalid" "$status" >> "$work/parameter-rejections.tsv"
done
if ! MEH_GZIP_CORE_BACKENDS='native llvm' sh tests/gzip/gzip_differential_test.sh "$work/compiler.sh" > "$work/run.log" 2>&1; then
	tail -n 70 "$work/run.log" >&2; exit 1
fi
[[ $(wc -l < "$work/build-calls.tsv") -eq 22 ]] || { cat "$work/build-calls.tsv" >&2; exit 1; }
for item in 'gzip core \[native\] passed:1' 'gzip core \[llvm\] passed:1' 'quick match::2' 'match length::2' 'match insert::2' 'inflate copy::3' 'short stream copy::3'; do
	pattern=${item%:*}; expected=${item##*:}
	[[ $(grep -c "^$pattern" "$work/run.log") -eq $expected ]] || { printf 'coverage mismatch: %s\n' "$item" >&2; exit 1; }
done
shasum -a 256 -c "$work/inputs.sha256" > "$work/input-after-check"
printf 'Both named core rows and every existing helper backend/coroutine row passed, with22 build calls rather than34; invalid selections fail before compilation.\n' > "$work/DONE"
cat "$work/DONE"
