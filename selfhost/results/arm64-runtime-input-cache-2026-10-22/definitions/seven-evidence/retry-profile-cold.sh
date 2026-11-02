#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
base=$root/.bench-work/evidence/arm64-runtime-input-cache
out=$base/cold-profile
[[ ! -e $out/compiler.trace && ! -e $out/cache && ! -e $out/DONE ]]
grep -Fq 'Probe checksum, hot/caller attribution, idle/cold exclusion and ten reader controls passed.' "$out/controls.log"
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 350000000 < 3000000000 ))
export TMPDIR=$base/tmp MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_LEAK MEH_MEMORY_STATS MEH_CORO_STATS MEH_RUNTIME_CACHE_CEILING MEH_MODULE_CACHE CXX
shasum -a 256 "$0" "$base/mehc" "$out/fixture/main.meh" > "$out/retry-inputs.sha256"
MEH_TRACE_PHASES=1 gtimeout -k 5 90 xctrace record --template 'Time Profiler' --no-prompt --time-limit 60s --output "$out/compiler.trace" --target-stdout "$out/compiler.stdout" --launch -- "$base/mehc" build "$out/fixture/main.meh" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/program" > "$out/compiler-record.log" 2>&1
"$out/program" > "$out/program.stdout" 2> "$out/program.stderr"
printf 'cold runtime profile\n' > "$out/expected.stdout"
cmp "$out/expected.stdout" "$out/program.stdout"
[[ ! -s $out/program.stderr ]]
xctrace export --input "$out/compiler.trace" --toc --output "$out/compiler-toc.xml" > "$out/compiler-export.log" 2>&1
xctrace export --input "$out/compiler.trace" --xpath '/trace-toc/run[@number="1"]/data/table[@schema="time-profile"]' --output "$out/compiler.xml" >> "$out/compiler-export.log" 2>&1
ruby -rrexml/document -e 'd=REXML::Document.new(File.read(ARGV[0]));p=REXML::XPath.match(d,"/trace-toc/run/info/target/process");raise "target" unless p.size==1 && p[0].attributes["name"]=="mehc" && p[0].attributes["return-exit-status"]=="0";puts p[0].attributes["pid"]' "$out/compiler-toc.xml" > "$out/compiler.pid"
ruby "$out/callers.rb" "$out/compiler.xml" mehc "$(cat "$out/compiler.pid")" "$out/analysis" > "$out/reader.log" 2>&1
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
shasum -a 256 -c "$out/retry-inputs.sha256" > "$out/retry-inputs-after"
touch "$out/DONE"
