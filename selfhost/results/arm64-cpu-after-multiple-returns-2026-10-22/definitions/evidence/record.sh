#!/usr/bin/env bash
set -euo pipefail
root=/Users/orb/src/meh
out=$root/.bench-work/evidence/arm64-cpu-after-multiple-returns
producer=$out/producer/mehc
cd "$root"
[[ ! -e $out/probe.trace && ! -e $out/compiler.trace ]] || exit 1
used_kib=$(du -sk "$root/.bench-work" | awk '{print $1}')
(( used_kib * 1024 + 125000000 < 3000000000 )) || exit 1
git rev-parse HEAD > "$out/revision-before"
git status --porcelain > "$out/status-before"
git ls-files -z mehc stdlib scripts | xargs -0 shasum -a 256 > "$out/sources.sha256"
shasum -a 256 "$producer" "$0" "$out/read-profile.rb" "$out/callers.rb" "$out/controls.rb" "$out/probe.c" > "$out/inputs.sha256"
shasum -a 256 "$(command -v xctrace)" "$(command -v clang)" /usr/bin/time >> "$out/inputs.sha256"
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT CXX
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon MEH_CACHE_DIR=$out/compiler-cache
export TMPDIR=$out/tmp
mkdir -p "$TMPDIR"
xctrace version > "$out/profiler-version"
clang -std=c11 -O2 -g -fno-omit-frame-pointer -Wall -Wextra -Werror "$out/probe.c" -o "$out/probe"
gtimeout -k 5 40 xctrace record --template 'Time Profiler' --no-prompt --time-limit 20s --output "$out/probe.trace" --target-stdout "$out/probe.stdout" --launch -- "$out/probe" > "$out/probe-record.log" 2>&1
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 60000000 < 3000000000 )) || exit 1
xctrace export --input "$out/probe.trace" --toc --output "$out/probe-toc.xml" > "$out/probe-export.log" 2>&1
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 60000000 < 3000000000 )) || exit 1
xctrace export --input "$out/probe.trace" --xpath '/trace-toc/run[@number="1"]/data/table[@schema="time-profile"]' --output "$out/probe.xml" >> "$out/probe-export.log" 2>&1
ruby "$out/controls.rb" > "$out/controls.log" 2>&1
printf 'Calibration passed; warming dependency cache.\n'
"$producer" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/output" > "$out/warm.stdout" 2> "$out/warm.stderr"
cp "$out/output" "$out/warm-output"
printf 'Warm build complete; recording compiler.\n'
gtimeout -k 5 180 xctrace record --template 'Time Profiler' --no-prompt --time-limit 150s --output "$out/compiler.trace" --target-stdout "$out/compiler.stdout" --launch -- "$producer" build "$root/mehc" --stdlib "$root/stdlib" --runtime full --static-runtime --static-stdlib -Obalanced --cpu generic --force -o "$out/output" > "$out/compiler-record.log" 2>&1
cmp "$out/warm-output" "$out/output"
"$out/output" check "$root/tests/toolchain/fixtures/arm64_reachability_edges.meh" --stdlib "$root/stdlib" > "$out/output-check.log" 2>&1
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 60000000 < 3000000000 )) || exit 1
xctrace export --input "$out/compiler.trace" --toc --output "$out/compiler-toc.xml" > "$out/compiler-export.log" 2>&1
(( $(du -sk "$root/.bench-work" | awk '{print $1}') * 1024 + 60000000 < 3000000000 )) || exit 1
xctrace export --input "$out/compiler.trace" --xpath '/trace-toc/run[@number="1"]/data/table[@schema="time-profile"]' --output "$out/compiler.xml" >> "$out/compiler-export.log" 2>&1
ruby -rrexml/document -e 'd=REXML::Document.new(File.read(ARGV[0])); p=REXML::XPath.match(d,"/trace-toc/run/info/target/process"); raise "target" unless p.size==1 && p[0].attributes["name"]=="mehc" && p[0].attributes["return-exit-status"]=="0"; puts p[0].attributes["pid"]' "$out/compiler-toc.xml" > "$out/compiler.pid"
/usr/bin/time -l ruby "$out/callers.rb" "$out/compiler.xml" mehc "$(cat "$out/compiler.pid")" "$out/compiler-analysis" > "$out/reader.log" 2> "$out/reader-resources"
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after-check"
shasum -a 256 -c "$out/sources.sha256" > "$out/sources-after-check"
git rev-parse HEAD > "$out/revision-after"
git status --porcelain > "$out/status-after"
cmp "$out/revision-before" "$out/revision-after"
cmp "$out/status-before" "$out/status-after"
shasum -a 256 "$out/output" > "$out/output.sha256"
printf 'Calibration, warm/profile image equality, frontend, streaming analysis and closing identities passed.\n' > "$out/DONE"
cat "$out/DONE"
