require 'digest'
b=File.expand_path(__dir__)
path=b+'/compare-builders.sh'
s=File.read(path)
snapshot=s[s.index('snapshot() {')...s.index('snapshot >"$out/sources.sha256"')]
build=s[s.index('build() {')...s.index('for variant in baseline candidate; do build cold')]
footer=s[s.index('snapshot >"$out/sources-after.sha256"')..-1]
raise 'harness extraction' unless snapshot && build && footer && build.end_with?("}\n")
prelude=<<'SH'
#!/usr/bin/env bash
set -euo pipefail
ROOT=/Users/orb/src/meh
base=$ROOT/.bench-work/evidence/arm64-fresh-concat
out=$base/compiler-pairs
samples=7
output_policy=per-builder
ar_tool=$(cat "$out/archive-tool")
[[ -f $base/COMPARE-DONE && -f $out/DONE ]] || exit 1
# Warm-only continuation reuses both existing caches. The first cohort's observed
# transient footprint was under 50 MB; reserve 65 MB here. Full cold runs retain
# their 125 MB guard. Keep the hard 3,000,000,000-byte ceiling.
(( $(du -sk "$ROOT/.bench-work" | awk '{print $1}') * 1024 + 65000000 < 3000000000 )) || exit 1
export MEHPROCS=1 MEH_LLVM_SHARDS=1 MEH_ARM64_PIPELINE=neon TMPDIR=$base/tmp MEH_CACHE_DIR=$out/cache
unset MEH_BACKEND MEH_BACKEND_OBJECT_ONLY MEH_RUNTIME MEH_RUNTIME_LIB MEH_PROFILE MEH_PROFILE_OUTPUT MEH_TRACE_PHASES MEH_TRACE_METRICS MEH_MEMORY_STATS MEH_LEAK MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT CXX MEH_LLVM_PREFIX MEH_CAPTURE_DIR
SELFHOST_SCRIPTS_DIR=$ROOT/scripts
. "$SELFHOST_SCRIPTS_DIR/selfhost-lib.sh"
shasum -a 256 -c "$base/extension-inputs.sha256" > "$base/extension-inputs-before"
shasum -a 256 -c "$out/builders.sha256" > "$base/extension-builders-before"
shasum -a 256 -c "$out/tools.sha256" > "$base/extension-tools-before"
SH
mid=<<'SH'
snapshot > "$base/extension-sources-before.sha256"
cmp "$out/sources.sha256" "$base/extension-sources-before.sha256" || exit 1
ruby - "$out" <<'CHECK'
out=ARGV.fetch(0)
rows=File.readlines(out+'/samples.tsv').drop(1).map{|s|s.split("\t")}
expected=[['cold','1','baseline'],['cold','1','candidate']]+(1..3).flat_map{|i|(i.even? ? %w[candidate baseline] : %w[baseline candidate]).map{|r|['warm',i.to_s,r]}}
abort 'first-three row order/count' unless rows.map{|r|r.first(3)}==expected
hashes=File.readlines(out+'/normalised-hashes.tsv').drop(1).map{|s|s.split("\t")}
golden=%w[baseline candidate].map{|r|[r,File.read(out+'/golden-'+r+'.sha256').strip]}.to_h
abort 'first-three output identities' unless hashes.map{|r|r.first(3)}==expected && hashes.all?{|r|r.fetch(3).strip==golden.fetch(r.fetch(2))}
CHECK
mkdir "$out/first-three"
for file in samples.tsv summary.tsv medians.tsv warm-timings.tsv normalised-hashes.tsv DONE; do
 cp "$out/$file" "$out/first-three/$file"
done
for ((sample=4; sample<=samples; sample++)); do
 order=(baseline candidate)
 if (( sample % 2 == 0 )); then order=(candidate baseline); fi
 for variant in "${order[@]}"; do build warm "$sample" "$variant"; done
done
ruby - "$out" <<'CHECK'
out=ARGV.fetch(0)
%w[samples.tsv normalised-hashes.tsv].each do |name|
 old=File.binread(out+'/first-three/'+name)
 abort 'changed first-three observations' unless File.binread(out+'/'+name).start_with?(old)
end
CHECK
SH
ending=<<'SH'
shasum -a 256 -c "$base/extension-inputs.sha256" > "$base/extension-inputs-after"
touch "$base/SEVEN-DONE"
SH
File.write(b+'/extend.sh',prelude+snapshot+build+mid+footer+ending)
File.write(b+'/extension-inputs.sha256',[b+'/extend.sh',path,__FILE__].map{|p|Digest::SHA256.file(p).hexdigest+'  '+p+"\n"}.join)
