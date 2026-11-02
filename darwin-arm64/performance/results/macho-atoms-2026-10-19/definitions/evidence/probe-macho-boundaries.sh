#!/usr/bin/env bash
# Run after the serial evidence queue: isolate atom boundaries and label metadata.
set -euo pipefail
root=/Users/orb/src/meh
out=${1:?new output directory required}
[[ ! -e $out ]]
mkdir -p "$out"
out=$(CDPATH= cd -- "$out" && pwd)
mc=$(sh "$root/scripts/llvm-tool.sh" llvm-mc)
cc=$(sh "$root/scripts/llvm-tool.sh" clang)
ld=$(sh "$root/scripts/llvm-tool.sh" ld64.lld)
sdk=$(xcrun --sdk macosx --show-sdk-path)
printf 'case\tunused_retained\tfunction_starts\texecutable_bytes\n' > "$out/summary.tsv"
for subsections in absent present; do
	for prefix in dot-L L; do
		name="$subsections-$prefix"
		label=Lprobe
		if [[ $prefix == dot-L ]]; then label=.Lprobe; fi
		assembly="$out/$name.s"
		if [[ $subsections == present ]]; then printf '.subsections_via_symbols\n' > "$assembly"; else : > "$assembly"; fi
		cat >> "$assembly" <<EOF
.section __TEXT,__text,regular,pure_instructions
.globl _main
.p2align 2
_main:
  mov w0, #0
  b $label
$label:
  ret
.globl _unused
.p2align 2
_unused:
  mov w0, #99
  ret
EOF
		"$mc" -triple=arm64-apple-macosx11.0 -filetype=obj "$assembly" -o "$out/$name.o" > "$out/$name.assemble.log" 2>&1
		"$cc" -target arm64-apple-macos11 -isysroot "$sdk" --ld-path="$ld" "$out/$name.o" \
			-Wl,-dead_strip -Wl,-map,"$out/$name.map" -o "$out/$name" > "$out/$name.link.log" 2>&1
		"$out/$name"
		nm -n "$out/$name" > "$out/$name.symbols"
		xcrun dyld_info -function_starts "$out/$name" > "$out/$name.function-starts"
		otool -l "$out/$name.o" > "$out/$name.object-load-commands"
		retained=0
		if rg -q ' T _unused$' "$out/$name.symbols"; then retained=1; fi
		starts=$(awk '$1 ~ /^0x[0-9A-Fa-f]+$/ { n++ } END { print n+0 }' "$out/$name.function-starts")
		bytes=$(stat -f %z "$out/$name")
		printf '%s\t%s\t%s\t%s\n' "$name" "$retained" "$starts" "$bytes" >> "$out/summary.tsv"
		# These are private disposable probe artifacts; retain their textual evidence.
		rm "$out/$name" "$out/$name.o"
	done
done
awk -F '\t' '
 $1 == "absent-dot-L" { a=$2; dot=$3; seen++ }
 $1 == "present-dot-L" { b=$2; seen++ }
 $1 == "present-L" { c=$2; temporary=$3; seen++ }
 END { if (seen != 3 || a != 1 || b != 0 || c != 0 || dot <= temporary || temporary != 1) exit 1 }
' "$out/summary.tsv"
printf 'unused code retention and label metadata controls passed\n' > "$out/DONE"
cat "$out/summary.tsv"
