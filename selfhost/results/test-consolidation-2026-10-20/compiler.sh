#!/usr/bin/env bash
set -euo pipefail
if [[ ${1:-} == build ]]; then
	printf '%s\t' "${MEH_BACKEND:-native}" >> "$MEH_GZIP_BUILD_CALLS"
	printf '%q ' "$@" >> "$MEH_GZIP_BUILD_CALLS"
	printf '\n' >> "$MEH_GZIP_BUILD_CALLS"
fi
exec /tmp/meh-arm64-resume-20261019/arm64-addsub-immediates/broad-validation/controls/compiler.sh "$@"
