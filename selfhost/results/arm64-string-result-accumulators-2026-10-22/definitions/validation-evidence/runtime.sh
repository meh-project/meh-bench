#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-string-result-accumulators
out=$base/runtime
pairs=$base/compiler-pairs
[[ -f $base/SEVEN-DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 75000000 < 3000000000 )) || exit 1
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_TRACE_PHASES MEH_LLVM_PREFIX
shasum -a 256 "$0" "$out/read-file.meh" "$out/input" "$pairs/builders/baseline" "$pairs/builders/candidate" > "$out/inputs.sha256"
for role in baseline candidate; do
 mv "$pairs/cache-$role" "$pairs/cache"
 if ! MEH_CACHE_DIR=$pairs/cache gtimeout -k 5 180 "$pairs/builders/$role" build "$out/read-file.meh" --stdlib "$main/stdlib" --runtime full --static-runtime --static-stdlib -O balanced --cpu generic --strip=never --force -o "$out/$role" > "$out/$role.build.log" 2>&1; then cat "$out/$role.build.log"; exit 1; fi
 mv "$pairs/cache" "$pairs/cache-$role"
 /opt/homebrew/opt/llvm/bin/llvm-objdump --disassemble-symbols=_mehfn.io.ReadAmount "$out/$role" > "$out/$role.readamount.asm"
 MEH_READ_INPUT=$out/input MEH_LEAK=1 gtimeout -k 5 60 "$out/$role" > "$out/$role.warm.stdout" 2> "$out/$role.warm.stderr"
done
ruby - "$out" <<'CHECK'
o=ARGV.fetch(0)
%w[baseline candidate].each do |role|
 expected=role=='baseline' ? 'strConcat' : 'strAppend'
 calls=File.read(o+'/'+role+'.readamount.asm').scan(/\bbl\s+[^\n]*<_mehfn\.(strAppend|strConcat)>/).flatten
 raise 'wrong lowering '+role unless calls==[expected]
 raise 'warm output '+role unless File.read(o+'/'+role+'.warm.stdout')=="read file ok: 16777216 bytes\n"
 raise 'warm leaks '+role unless File.read(o+'/'+role+'.warm.stderr')=="meh leak report: 0 object(s) never freed (0 bytes total)\n"
end
CHECK
printf 'sample\trole\twall_s\tuser_s\tsystem_s\tpeak_rss_bytes\texecutable_bytes\n' > "$out/samples.tsv"
for ((sample=1;sample<=7;sample++)); do
 order=(baseline candidate)
 if ((sample % 2 == 0)); then order=(candidate baseline); fi
 for role in "${order[@]}"; do
  prefix=$out/$sample-$role
  MEH_READ_INPUT=$out/input /usr/bin/time -l -o "$prefix.resources" gtimeout -k 5 60 "$out/$role" > "$prefix.stdout" 2> "$prefix.stderr"
  cmp "$out/$role.warm.stdout" "$prefix.stdout"
  [[ ! -s $prefix.stderr ]] || exit 1
  awk -v sample="$sample" -v role="$role" -v bytes="$(stat -f %z "$out/$role")" '
   $2=="real" {wall=$1;user=$3;sys=$5;seen++}
   $2=="maximum" && $3=="resident" {rss=$1;seen++}
   END {if(seen!=2 || rss<=0)exit 2;printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n",sample,role,wall,user,sys,rss,bytes}
  ' "$prefix.resources" >> "$out/samples.tsv"
 done
done
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
printf 'Both images match every input byte; exact lowering, leak controls, seven alternating warm pairs, output and closing identities pass. Timed peak RSS includes the timeout process tree; observer calibration and native-root profiling remain separate.\n' > "$out/DONE"
