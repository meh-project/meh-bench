#!/usr/bin/env bash
set -euo pipefail
out=${1:?new output directory required}
[[ ! -e $out ]]
mkdir "$out"
cat > "$out/parent.sh" <<'PARENT'
#!/usr/bin/env bash
set -euo pipefail
out=$1
printf '%s\n' "$$" > "$out/parent.pid"
perl -e '$blob = "x" x (256 * 1024 * 1024); sleep 4; print length($blob), "\n"' > "$out/child.stdout" &
child=$!
printf '%s\n' "$child" > "$out/child.pid"
for ((sample=0; sample<10; sample++)); do
 ps -o pid=,ppid=,rss=,comm= -p "$$,$child" >> "$out/processes.txt"
 sleep 0.1
done
wait "$child"
PARENT
/usr/bin/time -l -o "$out/resources" bash "$out/parent.sh" "$out" > "$out/parent.stdout" 2> "$out/parent.stderr"
[[ $(cat "$out/child.stdout") == 268435456 && ! -s $out/parent.stdout && ! -s $out/parent.stderr ]]
awk -v parent="$(cat "$out/parent.pid")" -v child="$(cat "$out/child.pid")" '
 $1==parent {if($3>p)p=$3; pn++}
 $1==child {if($3>c)c=$3; cn++}
 END {if(pn<1 || cn<1 || p<=0 || c<200000 || p>=50000)exit 1; printf "sampled_parent_peak_rss_bytes\t%.0f\nsampled_child_peak_rss_bytes\t%.0f\n",p*1024,c*1024}
' "$out/processes.txt" > "$out/summary.tsv"
awk '$2=="maximum" && $3=="resident" {if($1<200000000)exit 1;print "time_reported_maxrss_bytes\t" $1; n++} END {if(n!=1)exit 1}' "$out/resources" >> "$out/summary.tsv"
shasum -a 256 "$0" "$out/parent.sh" > "$out/tools.sha256"
printf 'isolated parent/child control proves time-l maximum may come from a descendant; not the parent compiler in general\n' > "$out/DONE"
