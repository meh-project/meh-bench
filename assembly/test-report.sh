#!/usr/bin/env bash
set -euo pipefail
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
work=$(mktemp -d /tmp/meh-build/asm-report-test.XXXXXX)
trap 'rm -rf -- "$work"' EXIT
for target in darwin-arm64 darwin-amd64; do
	for opt in balanced size; do
		dir=$work/$target/$opt
		mkdir -p "$dir"
		# Deliberately non-executable. The inspector must only read the fixture.
		printf 'static test image\n' >"$dir/image"
		touch "$dir/image.s"
	done
done
cat >"$work/mob" <<'MOB'
#!/usr/bin/env bash
case "$2" in *darwin-arm64*) machine=16777228 ;; *) machine=16777223 ;; esac
code=1000
if [[ $2 == */size/image && $machine == 16777223 ]]; then code=950; fi
printf '{"schema":"mob/v1","format":"Mach-O","machine":%s,"fileType":2,"fileBytes":16384,"sections":[{"name":"__text","fileBytes":"%s"}],"symbols":[{"name":"other","section":1}],"dependencies":[]}' "$machine" "$code"
MOB
chmod +x "$work/mob"
MOB="$work/mob" "$root/asm-bench" inspect "$work" --case integer >"$work/report"
grep -q 'code 1000 -> 1000 (delta 0)' "$work/report"
grep -q 'code 1000 -> 950 (delta -50)' "$work/report"
test "$(grep -c 'file 16384 -> 16384 (delta 0)' "$work/report")" -eq 2
test "$(grep -c 'Investigate: code-section reduction below 1%' "$work/report")" -eq 1
