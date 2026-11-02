#!/usr/bin/env bash

# Resolve the compiler named by a benchmark variable. The default is the
# installed/self-hosted compiler on PATH; checkout paths are deliberately not
# used because they can be stale relative to the sources under test.
if [ -n "${ROOT:-}" ]; then
	if [ -z "${MEH_RUNTIME:-}" ] && [ -f "${MEH_BOOTSTRAP_ROOT:-$ROOT/../meh-bootstrap}/v0/runtime/meh_runtime.cpp" ]; then
		export MEH_RUNTIME="${MEH_BOOTSTRAP_ROOT:-$ROOT/../meh-bootstrap}/v0/runtime/meh_runtime.cpp"
	fi
fi

bench_resolve_compiler() {
	local variable="$1"
	local requested="${!variable:-mehc}"
	local resolved=""
	if [ -f "$requested" ] && [ -x "$requested" ]; then
		resolved="$requested"
	else
		resolved="$(command -v "$requested" 2>/dev/null || true)"
	fi
	if [ -z "$resolved" ] || [ ! -f "$resolved" ] || [ ! -x "$resolved" ]; then
		echo "error: mehc not found on PATH (set $variable to an executable)" >&2
		return 1
	fi
	printf -v "$variable" '%s' "$resolved"
}

bench_compiler_version() {
	version="$("$1" version 2>/dev/null || true)"
	if [ -z "$version" ]; then
		version="$("$1" -v 2>/dev/null || true)"
	fi
	printf '%s\n' "$version" | head -1
}

bench_report_compiler() {
	local label="$1"
	local compiler="$2"
	local path="$compiler"
	local version
	if [ -x "$compiler" ]; then
		path="$(cd "$(dirname "$compiler")" && pwd -P)/$(basename "$compiler")"
	fi
	version="$(bench_compiler_version "$compiler")"
	printf '%s compiler: %s\n' "$label" "$path"
	printf '%s version: %s\n' "$label" "${version:-version unavailable}"
}
