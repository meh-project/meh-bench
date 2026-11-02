#!/bin/bash
# Serial complete compiler-project builds; run only after correctness jobs stop.
set -euo pipefail
source_root=${1:?source archive required}
builder=${2:?compiler required}
work=${3:?fresh report directory required}
pairs=${4:-7}
[[ $source_root = /* && $builder = /* && $work = /* ]]
[[ -f $source_root/mehc/mehkfile && -d $source_root/stdlib && ! -e $source_root/.git ]]
[[ $pairs =~ ^[1-9][0-9]*$ && ! -e $work ]]
mkdir -p "$work/logs" "$work/verify"
export MEH_CACHE_DIR=$work/cache MEH_TRACE_PHASES=1
export MEH_LLVM_PREFIX=/tmp/meh-no-llvm-proof MEH_POISON_LOG=$work/poison.log
export MEH_ARM64_PIPELINE=neon
unset CC CXX MEH_BACKEND MEH_BACKEND_OBJECT_ONLY DYLD_LIBRARY_PATH LD_LIBRARY_PATH
unset MEH_RUNTIME MEH_RUNTIME_LIB MEHPROCS MEH_LEAK MEH_STACK_SIZE MEH_STACK_LIMIT MEH_ARENA_SIZE
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
SELFHOST_SCRIPTS_DIR=/Users/orb/src/meh/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
{
 date -u
 sw_vers
 uname -m
 sysctl machdep.cpu.brand_string hw.ncpu hw.memsize
 "$builder" version
 shasum -a 256 "$builder" "$0"
 printf 'source archive: %s\ncache root: %s\npairs: %s\n' "$source_root" "$MEH_CACHE_DIR" "$pairs"
 printf 'backend: automatic native Darwin/arm64; pipeline: neon; optimisation: project default (balanced)\n'
 printf 'static stdlib: embedded in compiler; stdlib_s=0 means no separate library build\n'
 printf 'compiler/controller: residual wall time, including wrapper preparation and process startup\n'
} > "$work/metadata.txt"
find "$source_root/mehc" "$source_root/stdlib" -type f \( -name '*.meh' -o -name '*.c' -o -name '*.s' -o -name '*.h' -o -name mehkfile \) ! -path "$source_root/mehc/meh_runtime.h" ! -path "$source_root/mehc/meh_std.h" -exec shasum -a 256 {} + | sort > "$work/source-inputs.sha256"
printf 'pair\tmode\tcache\ttotal_s\truntime_s\tstdlib_s\tcompiler_and_controller_s\tcompiler_cached\n' > "$work/samples.tsv"
cd "$source_root/mehc"
for ((pair=1; pair<=pairs; pair++)); do
 if (( pair % 2 )); then modes='static dynamic'; else modes='dynamic static'; fi
 for mode in $modes; do
  rm -rf "$MEH_CACHE_DIR"
  rm -f mehc libmeh_runtime.dylib libmeh_std.dylib meh_runtime.h meh_std.h
  set --
  if [[ $mode = static ]]; then set -- --static-runtime --static-stdlib; fi
  for cache in cold warm; do
   log=$work/logs/$pair-$mode-$cache.log
   /usr/bin/time -p "$builder" build --stdlib "$source_root/stdlib" "$@" > "$log" 2>&1
   awk -f /Users/orb/src/meh/bench/selfhost/phase-summary.awk "$log" > "$log.phases"
   awk -v pair="$pair" -v mode="$mode" -v cache="$cache" '
    $1 == "real" { wall=$2; walls++ }
    $1 == "MEH_PHASE" && $2 == "END" && $5 == "ok" && $7 == "meh-library" {
     duration=$4; sub(/ms$/, "", duration)
     if ($6 ~ /\/libmeh_runtime\.(a|dylib)$/) { runtime+=duration/1000; runtime_count++ }
     else if ($6 ~ /\/libmeh_std\.dylib$/) { stdlib+=duration/1000; stdlib_count++ }
     else errors++
    }
    /mehc: up to date \(cached\)/ { cached=1 }
    END {
     expected_stdlib=(mode == "dynamic" ? 1 : 0)
     if (walls != 1 || runtime_count != 1 || stdlib_count+0 != expected_stdlib || errors || wall < runtime+stdlib) exit 2
     printf "%d\t%s\t%s\t%.3f\t%.3f\t%.3f\t%.3f\t%d\n", pair,mode,cache,wall,runtime,stdlib,wall-runtime-stdlib,cached
    }' "$log" > "$work/row"
   program=$source_root/mehc/mehc
   (cd "$work/verify"; "$program" version) > "$log.version"
   digest=$(selfhost_hash "$program" "$work")
   if [[ -f $work/$mode.expected ]]; then
    [[ $digest = "$(cat "$work/$mode.expected")" ]]
   else printf '%s\n' "$digest" > "$work/$mode.expected"; fi
   cat "$work/row" | tee -a "$work/samples.tsv"
   [[ ! -s $MEH_POISON_LOG ]]
  done
 done
done
find "$source_root/mehc" "$source_root/stdlib" -type f \( -name '*.meh' -o -name '*.c' -o -name '*.s' -o -name '*.h' -o -name mehkfile \) ! -path "$source_root/mehc/meh_runtime.h" ! -path "$source_root/mehc/meh_std.h" -exec shasum -a 256 {} + | sort > "$work/source-inputs.after.sha256"
cmp "$work/source-inputs.sha256" "$work/source-inputs.after.sha256"
