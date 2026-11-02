#!/usr/bin/env bash
set -euo pipefail
work=/tmp/meh-arm64-resume-20261019
out=${1:?new measurement directory required}
[[ ! -e $out && -e $work/macho-step-v2/VALIDATED ]]
mkdir "$out"
mc=$(sh /Users/orb/src/meh/scripts/llvm-tool.sh llvm-mc)
readobj=$(sh /Users/orb/src/meh/scripts/llvm-tool.sh llvm-readobj)
# The baseline assembly is retained with the original captured link, not its re-link.
baseline=$work/compiler-size-probe/baseline/main.s
candidate=$work/compiler-size-probe/comparison-v2/both/main.s
shasum -a 256 "$baseline" "$candidate" "$mc" "$readobj" "$0" > "$out/inputs.sha256"
"$mc" --version > "$out/llvm-mc-version"
uname -a > "$out/host"
sysctl -n machdep.cpu.brand_string >> "$out/host"
printf 'isolated captured compiler assembly; generic aarch64-apple-macos11.0 +crc; first observations separate from seven alternating warm pairs; filesystem caches not flushed; no dependency cache; no phase tracing; no other benchmark or validation builds; each configuration must repeat its own object hash\n' > "$out/policy"
printf 'state\tsample\tvariant\twall_s\tuser_s\tsystem_s\tassembler_peak_rss_bytes\tobject_bytes\tobject_sha256\n' > "$out/samples.tsv"
trap 'rm -f "$out/main.o"' EXIT
build() {
	local state=$1 sample=$2 variant=$3 source prefix digest golden
	source=$baseline
	if [[ $variant == candidate ]]; then source=$candidate; fi
	prefix=$out/$state-$sample-$variant
	if ! /usr/bin/time -l -o "$prefix.resources" "$mc" -triple=aarch64-apple-macos11.0 -mattr=+crc -filetype=obj "$source" -o "$out/main.o" > "$prefix.log" 2>&1; then
		tail -n 60 "$prefix.log" >&2; return 1
	fi
	digest=$(shasum -a 256 "$out/main.o" | awk '{print $1}')
	golden=$out/$variant.sha256
	if [[ $state == initial ]]; then
		printf '%s\n' "$digest" > "$golden"
		"$readobj" --file-headers --sections "$out/main.o" > "$out/$variant.sections"
	fi
	[[ $digest == "$(cat "$golden")" ]]
	awk -v state="$state" -v sample="$sample" -v variant="$variant" -v digest="$digest" -v bytes="$(stat -f %z "$out/main.o")" '
		$2 == "real" { wall=$1; user=$3; system_s=$5; seen++ }
		$2 == "maximum" && $3 == "resident" { rss=$1; seen++ }
		END { if (seen != 2 || rss <= 0) exit 2;
			printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n",state,sample,variant,wall,user,system_s,rss,bytes,digest }
	' "$prefix.resources" >> "$out/samples.tsv"
}
for variant in baseline candidate; do build initial 1 "$variant"; done
for sample in 1 2 3 4 5 6 7; do
	order=(baseline candidate)
	if (( sample % 2 == 0 )); then order=(candidate baseline); fi
	for variant in "${order[@]}"; do build warm "$sample" "$variant"; done
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-validation"
printf 'initial observations and seven warm alternating pairs passed; all per-variant object hashes repeat\n' > "$out/DONE"
