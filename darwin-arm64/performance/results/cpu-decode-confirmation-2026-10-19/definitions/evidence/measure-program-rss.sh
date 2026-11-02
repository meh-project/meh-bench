#!/usr/bin/env bash
set -euo pipefail
prepared=${1:?prepared directory required}
out="$prepared/programme-rss"
[[ ! -e $out ]]; mkdir "$out"
timeout_bin=$(command -v gtimeout || command -v timeout)
shasum -a 256 -c "$prepared/programs.sha256" > "$out/program-validation-before"
printf 'fixture\tbackend\tpeak_rss_bytes\n' > "$out/summary.tsv"
while IFS= read -r fixture; do
 while IFS= read -r backend; do
  cell="$out/$fixture/$backend"; mkdir -p "$cell"
  if ! "$timeout_bin" -k 5 30 /usr/bin/time -l -o "$cell/resources" "$prepared/builds/$fixture/$backend/program" > "$cell/stdout" 2> "$cell/stderr"; then
   cat "$cell/stdout" "$cell/stderr" >&2; exit 1
  fi
  cmp "$prepared/inputs/$fixture.expected" "$cell/stdout"
  [[ ! -s $cell/stderr ]]
  awk -v fixture="$fixture" -v backend="$backend" '$2 == "maximum" && $3 == "resident" { rss=$1; seen++ }
   END { if (seen != 1 || rss <= 0) exit 2; printf "%s\t%s\t%s\n",fixture,backend,rss }' "$cell/resources" >> "$out/summary.tsv"
 done < "$prepared/backends.txt"
done < "$prepared/fixtures.txt"
shasum -a 256 -c "$prepared/programs.sha256" > "$out/program-validation-after"
printf 'Single direct programme observations; no batch shell in measured process; RSS includes stacks and runtime memory, not a live-heap measurement\n' > "$out/DONE"
