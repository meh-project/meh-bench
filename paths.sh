#!/usr/bin/env bash
# Sourced by runners; resolve overrides before any runner changes directory.
bench_path_error() { printf 'error: %s; set %s\n' "$1" "$2" >&2; }
MEH_BENCH_ROOT=${MEH_BENCH_ROOT:-$_bench_checkout}
if [ ! -d "$MEH_BENCH_ROOT/selfhost" ] || [ ! -d "$MEH_BENCH_ROOT/darwin-arm64" ]; then
	bench_path_error "benchmark checkout missing: $MEH_BENCH_ROOT" MEH_BENCH_ROOT
	exit 1
fi
MEH_BENCH_ROOT=$(CDPATH= cd -- "$MEH_BENCH_ROOT" && pwd -P)
MEH_COMPILER_ROOT=${MEH_COMPILER_ROOT:-$MEH_BENCH_ROOT/../meh}
if [ ! -d "$MEH_COMPILER_ROOT/mehc" ] || [ ! -d "$MEH_COMPILER_ROOT/stdlib" ]; then
	bench_path_error "compiler checkout missing: $MEH_COMPILER_ROOT" MEH_COMPILER_ROOT
	exit 1
fi
MEH_COMPILER_ROOT=$(CDPATH= cd -- "$MEH_COMPILER_ROOT" && pwd -P)
MEH_BOOTSTRAP_ROOT=${MEH_BOOTSTRAP_ROOT:-$MEH_COMPILER_ROOT/../meh-bootstrap}
export MEH_BENCH_ROOT MEH_COMPILER_ROOT MEH_BOOTSTRAP_ROOT

# Checkpoints cover revisions, tracked edits, untracked files and deletions in
# both repositories. Exclude the checkpoint itself when it lives in either tree.
bench_source_identity() {
	local checkout file absolute
	for checkout in "$MEH_COMPILER_ROOT" "$MEH_BENCH_ROOT"; do
		git -C "$checkout" rev-parse HEAD || return
		while IFS= read -r -d '' file; do
			absolute="$checkout/$file"
			[[ "$absolute" != "${CHECKPOINT:-}" && "$absolute" != "${MEH_CHECKPOINT_FILE:-}" ]] || continue
			if [[ -f "$absolute" ]]; then shasum -a 256 "$absolute" || return
			else printf 'missing:%s\n' "$absolute"; fi
		done < <(git -C "$checkout" ls-files --cached --others --exclude-standard -z)
	done
}
