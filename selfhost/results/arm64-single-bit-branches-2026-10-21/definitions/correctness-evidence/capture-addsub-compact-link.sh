#!/usr/bin/env bash
set -euo pipefail
real=${MEH_FRAME_REAL_CXX:?real clang++ required}
capture=${MEH_FRAME_CAPTURE:?capture directory required}
target=${MEH_FRAME_OUTPUT:?target output required}
output=
previous=
for argument in "$@"; do
	if [[ $previous == -o ]]; then output=$argument; fi
	previous=$argument
done
if [[ $output == "$target" || $output == */link/meh_link ]]; then
	mkdir -p "$capture/objects"
	printf 'original\tcaptured\n' > "$capture/objects.tsv"
	: > "$capture/archive-inputs.sha256"
	index=0
	for argument in "$@"; do
		case $argument in
			*.o)
				[[ -s $argument ]] || { printf "missing linker input: %s\n" "$argument" >&2; exit 1; }
				copy=$capture/objects/$index-${argument##*/}
				cp "$argument" "$copy"
				printf '%s\t%s\n' "$argument" "$copy" >> "$capture/objects.tsv"
				if [[ ${argument##*/} == main.o && -s ${argument%/*}/main.s ]]; then
					cp "${argument%/*}/main.s" "$capture/main.s"
				fi
				index=$((index + 1))
				;;
			*.a)
				[[ -s $argument ]] || { printf "missing linker input: %s\n" "$argument" >&2; exit 1; }
				shasum -a 256 "$argument" >> "$capture/archive-inputs.sha256"
				;;
		esac
	done
	[[ $index -gt 0 ]] || { printf "no target objects captured\n" >&2; exit 1; }
	printf '%s\0' "$real" "$@" "-Wl,-map,$capture/link.map" > "$capture/link-arguments.nul"
	exec "$real" "$@" "-Wl,-map,$capture/link.map"
fi
exec "$real" "$@"
