#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-gzip-overlap-flush-20261018/fixpoint
mkdir "$out"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache"
rg --files "$root/mehc" "$root/stdlib" -g '*.meh' -g '*.c' -g '*.h' -g '*.s' -g '*.ll' | LC_ALL=C sort | xargs shasum -a 256 > "$out/sources.sha256"
builder=/tmp/meh-clz-code-index-20261018/fixpoint/third
for generation in first second third; do
	if ! gtimeout -k 5 600 "$builder" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/$generation" > "$out/$generation.log" 2>&1; then
		cat "$out/$generation.log"; exit 1
	fi
	builder="$out/$generation"
	"$builder" version > "$out/$generation.version"
	echo "$generation built"
done
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
selfhost_compare "$out/second" "$out/third" "$out"
selfhost_hash "$out/third" "$out" > "$out/normalised.sha256"
shasum -a 256 -c "$out/sources.sha256" > "$out/source-guard.log" 2>&1
shasum -a 256 "$out/first" "$out/second" "$out/third" > "$out/programs.sha256"
echo 'three-generation native fixpoint and full source guard passed'
