#!/usr/bin/env bash
# Preserve precisely the inputs to one diagnostic executable link.
set -euo pipefail
real=${MEH_AUDIT_REAL_CXX:?real clang++ required}
capture=${MEH_AUDIT_CAPTURE:?capture directory required}
target=${MEH_AUDIT_OUTPUT:?diagnostic output required}
output=
previous=
for argument in "$@"; do
	if [[ $previous == -o ]]; then output=$argument; fi
	previous=$argument
done
if [[ $output == "$target" ]]; then
	mkdir -p "$capture/objects"
	printf 'original\tcaptured\n' > "$capture/objects.tsv"
	index=0
	for argument in "$@"; do
		case $argument in
			*.o|*.a)
				[[ -f $argument ]]
				copy="$capture/objects/$index-${argument##*/}"
				cp "$argument" "$copy"
				printf '%s\t%s\n' "$argument" "$copy" >> "$capture/objects.tsv"
				if [[ ${argument##*/} == main.o ]]; then cp "${argument%/*}/main.s" "$capture/main.s"; fi
				index=$((index + 1))
				;;
		esac
	done
	printf '%s\0' "$real" "$@" "-Wl,-map,$capture/link.map" > "$capture/link-arguments.nul"
	printf '%q\n' "$real" "$@" "-Wl,-map,$capture/link.map" > "$capture/link-arguments.txt"
	exec "$real" "$@" "-Wl,-map,$capture/link.map"
fi
exec "$real" "$@"
