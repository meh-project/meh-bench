#!/usr/bin/env bash
set -euo pipefail
out=/tmp/meh-codegen-overhaul/raw5-prototype/publication-long
timeout_bin=$(command -v gtimeout || command -v timeout)
[[ -f $out/PREPARED && ! -e $out/samples.tsv ]]
unset MEH_PROFILE_OUTPUT MEH_CORO_TRACE_OUTPUT MEH_CORO_SECRECY MEH_CORO_STATS
unset MEH_ARENA_SIZE MEH_ARENA MEH_STACK_SIZE MEH_STACK_LIMIT MEH_LEAK
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-validation-before"
shasum -a 256 -c "$out/programs.sha256" > "$out/program-validation-before"
printf 'fixture\tprocs\ttasks\tcompiler\trepeat\ttime_ns\tpeak_rss_bytes\n' > "$out/samples.tsv"
printf 'fixture\tprocs\ttasks\tcompiler\tmedian_ns\tp95_ns\tmax_ns\tmax_rss_bytes\n' > "$out/summary.tsv"
for fixture in fanout spawnwarm; do
 for procs in 1 2 4 10; do
  for tasks in 10000 100000; do
   echo "measuring $fixture workers=$procs tasks=$tasks"
   for repeat in {1..51}; do
    native=(baseline final)
    if ((repeat % 2 == 0)); then native=(final baseline); fi
    case $(((repeat - 1) % 3)) in
     0) order=(inside "${native[@]}") ;;
     1) order=("${native[0]}" inside "${native[1]}") ;;
     2) order=("${native[@]}" inside) ;;
    esac
    for compiler in "${order[@]}"; do
     cell="$out/$fixture/$procs/$tasks/$repeat-$compiler"
     mkdir -p "$cell"
     if ! MEHPROCS="$procs" BENCH_TASKS="$tasks" MEH_CORO_STATS=0 MEH_LEAK=0 "$timeout_bin" -k 5 120 "$out/builds/$fixture-$compiler" > "$cell/stdout" 2> "$cell/stderr"; then cat "$cell/stdout" "$cell/stderr" >&2; exit 1; fi
     [[ ! -s $cell/stderr ]] || { cat "$cell/stderr" >&2; exit 1; }
     awk -v fixture="$fixture" -v tasks="$tasks" '
      NR==1 {if ($1!=fixture || $2!=tasks || $3!="->" || $4!=tasks) exit 1}
      NR==2 {if ($1!="bench_time_ns" || $2!~/^[0-9]+$/ || $2==0 || NF!=2) exit 1; t=$2}
      NR==3 {if ($1!="bench_peak_rss_bytes" || $2!~/^[0-9]+$/ || $2==0 || NF!=2) exit 1; rss=$2}
      END {if (NR!=3 || !t || !rss) exit 1; printf "%s\t%s\n",t,rss}' "$cell/stdout" > "$cell/values"
     printf '%s\t%d\t%d\t%s\t%d\t%s\n' "$fixture" "$procs" "$tasks" "$compiler" "$repeat" "$(cat "$cell/values")" >> "$out/samples.tsv"
    done
   done
   for compiler in baseline final inside; do
    awk -F '\t' -v f="$fixture" -v p="$procs" -v n="$tasks" -v c="$compiler" \
     '$1==f && $2==p && $3==n && $4==c {print $6,$7}' "$out/samples.tsv" | sort -n > "$out/sorted"
    awk -v f="$fixture" -v p="$procs" -v n="$tasks" -v c="$compiler" \
     'NR==26 {median=$1} NR==49 {p95=$1} {maximum=$1; if($2>rss) rss=$2} END {if(NR!=51) exit 1; printf "%s\t%d\t%d\t%s\t%s\t%s\t%s\t%s\n",f,p,n,c,median,p95,maximum,rss}' "$out/sorted" >> "$out/summary.tsv"
   done
  done
 done
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/input-validation-after"
shasum -a 256 -c "$out/programs.sha256" > "$out/program-validation-after"
printf 'all2448 fifty-one-pair native plus interleaved inside-lock control runs passed; identities unchanged\n' > "$out/DONE"
