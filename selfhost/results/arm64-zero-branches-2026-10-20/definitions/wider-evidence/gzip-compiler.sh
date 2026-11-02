#!/usr/bin/env bash
set -euo pipefail
compiler=${MEH_VALIDATION_COMPILER:?validation compiler required}
if [[ ${1:-} == build ]]; then
	has_stdlib=false
	for argument in "$@"; do
		case $argument in --stdlib|--stdlib=*) has_stdlib=true ;; esac
	done
	if [[ $has_stdlib == false ]]; then set -- "$@" --stdlib /Users/orb/src/meh/stdlib; fi
	exec "$compiler" "$@" --runtime full --static-runtime --static-stdlib
fi
exec "$compiler" "$@"
