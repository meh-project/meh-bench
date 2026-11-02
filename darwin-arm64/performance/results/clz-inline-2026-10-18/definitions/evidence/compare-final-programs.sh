#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=/tmp/meh-clz-code-index-20261018
mkdir -p "$out/final-programs"
unset MEH_RUNTIME MEH_RUNTIME_LIB MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_LEAK MEH_CORO_STATS
export MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR="$out/cache-final-programs"
SELFHOST_SCRIPTS_DIR="$root/scripts"
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
printf 'source\tbaseline_sha256\tcandidate_sha256\n' > "$out/final-programs/normalised.tsv"
for source in "$root"/bench/coro/meh/*.meh "$root"/bench/gzip/compare/meh/*.meh; do
	name=$(basename "$(dirname "$source")")-$(basename "$source" .meh)
	for variant in baseline candidate; do
		compiler=/tmp/meh-coro-scalar-inline-20261018/fixpoint/third
		if [[ $variant == candidate ]]; then compiler="$out/fixpoint/third"; fi
		if ! gtimeout -k 5 180 "$compiler" build "$source" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --force -o "$out/final-programs/$name-$variant" > "$out/final-programs/$name-$variant.build.log" 2>&1; then
			cat "$out/final-programs/$name-$variant.build.log"; exit 1
		fi
	done
	left=$(selfhost_hash "$out/final-programs/$name-baseline" "$out/final-programs")
	right=$(selfhost_hash "$out/final-programs/$name-candidate" "$out/final-programs")
	printf '%s\t%s\t%s\n' "${source#"$root/"}" "$left" "$right" >> "$out/final-programs/normalised.tsv"
	[[ $left == "$right" ]] || { echo "changed: $source"; exit 1; }
	echo "identical: ${source#"$root/"}"
done
