#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-codegen-overhaul/coro-loop-cache
builder=/tmp/meh-codegen-overhaul/preserved-carriers/fixpoint/third
for backend in '' llvm; do
	name=${backend:-direct}
	if ! MEH_BACKEND=$backend MEH_CACHE_DIR="$work/guard-cache" "$builder" build "$work/guard-unit" --stdlib /Users/orb/src/meh/stdlib \
		--runtime full --static-runtime --static-stdlib --force -o "$work/guard-$name" > "$work/guard-$name.log" 2>&1; then
		cat "$work/guard-$name.log" >&2; exit 1
	fi
	"$work/guard-$name"
done
