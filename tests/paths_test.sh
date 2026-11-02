#!/usr/bin/env bash
set -euo pipefail
bench=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
compiler=${MEH_COMPILER_ROOT:-$bench/../meh}
tmp=$(mktemp -d)
tmp=$(CDPATH= cd -- "$tmp" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/layout with spaces/meh" "$tmp/layout with spaces/meh-bench" "$tmp/elsewhere"
ln -s "$compiler/mehc" "$tmp/layout with spaces/meh/mehc"
ln -s "$compiler/stdlib" "$tmp/layout with spaces/meh/stdlib"
ln -s "$bench/selfhost" "$tmp/layout with spaces/meh-bench/selfhost"
ln -s "$bench/darwin-arm64" "$tmp/layout with spaces/meh-bench/darwin-arm64"
(
	cd "$tmp/elsewhere"
	unset MEH_BENCH_ROOT MEH_COMPILER_ROOT MEH_BOOTSTRAP_ROOT
	_bench_checkout="$tmp/layout with spaces/meh-bench"
	. "$bench/paths.sh"
	[[ $MEH_COMPILER_ROOT == "$tmp/layout with spaces/meh" ]]
	. "$compiler/scripts/bench-lib.sh"
	unset MEH_BENCH_ROOT
	bench_require_root "$MEH_COMPILER_ROOT"
	[[ $MEH_BENCH_ROOT == "$tmp/layout with spaces/meh-bench" ]]
)
(
	cd "$tmp/elsewhere"
	export MEH_COMPILER_ROOT="$tmp/layout with spaces/meh" MEH_BENCH_ROOT="$tmp/layout with spaces/meh-bench"
	bash "$bench/acceptance/run-direct.sh" --list --test darwin-interface-matrix > "$tmp/selected"
	[[ $(grep -vc '^#' "$tmp/selected") == 1 ]]
	bash "$bench/darwin-arm64/run.sh" --list > "$tmp/listed"
	grep -q check_interface_multi_results "$tmp/listed"
)
for kind in compiler benchmark; do
	if (
		_bench_checkout=$bench
		export MEH_COMPILER_ROOT=$compiler MEH_BENCH_ROOT=$bench
		case $kind in compiler) MEH_COMPILER_ROOT=$tmp/missing ;; benchmark) MEH_BENCH_ROOT=$tmp/missing ;; esac
		. "$bench/paths.sh"
	) > "$tmp/$kind.log" 2>&1; then exit 1; fi
	grep -q "$kind checkout missing" "$tmp/$kind.log"
done
if ( . "$compiler/scripts/bench-lib.sh"; MEH_BENCH_ROOT=$tmp/missing; bench_require_root "$compiler" ) > "$tmp/fixture.log" 2>&1; then exit 1; fi
grep -q 'set MEH_BENCH_ROOT' "$tmp/fixture.log"
printf 'benchmark paths: sibling defaults, spaces, overrides, foreign working directory, listing, selection and missing checkouts pass\n'
