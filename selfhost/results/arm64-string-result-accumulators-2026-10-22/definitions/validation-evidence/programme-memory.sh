#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-string-result-accumulators
out=$base/programme-memory
observer=$base/memory/tool/observe
[[ -f $base/memory/DONE && ! -e $out/DONE ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 50000000 < 3000000000 )) || exit 1
mkdir -p "$out"
ruby - "$base" <<'PREPARE'
require 'digest'
b=ARGV.fetch(0)
raise 'input already exists' if File.exist?(b+'/runtime/input')
File.binwrite(b+'/runtime/input','abcdefghijklmnop'*1048576)
records=File.readlines(b+'/seven-payload.sha256').map { |l| h,p=l.chomp.split('  ',2); [p,h] }.to_h
%w[baseline candidate].each do |role|
 p=b+'/runtime/'+role
 rel=p.delete_prefix('/Users/orb/src/meh/')
 raise 'programme identity '+role unless Digest::SHA256.file(p).hexdigest==records.fetch(rel)
end
PREPARE
shasum -a 256 -c "$base/runtime/inputs.sha256" > "$out/original-inputs-after"
shasum -a 256 "$0" "$observer" "$base/runtime/baseline" "$base/runtime/candidate" > "$out/inputs.sha256"
unset MEH_PROFILE MEH_LEAK MEH_MEMORY_STATS MEH_CORO_STATS MEH_TRACE_PHASES
export MEHPROCS=1
for role in baseline candidate; do
 if ! MEH_READ_INPUT=$base/runtime/input gtimeout -k 5 60 "$observer" "$out/$role.kernel.tsv" "$out/$role.rss.tsv" -- "$base/runtime/$role" > "$out/$role.stdout" 2> "$out/$role.stderr"; then cat "$out/$role.stderr"; exit 1; fi
 cmp "$base/runtime/$role.warm.stdout" "$out/$role.stdout"
 [[ ! -s $out/$role.stderr ]] || exit 1
done
ruby - "$out" <<'CHECK'
require 'csv'
o=ARGV.fetch(0)
CSV.open(o+'/summary.tsv','w',col_sep:"\t") do |csv|
 csv << %w[role kernel_peak_rss_bytes sampled_peak_rss_bytes kernel_peak_footprint_bytes samples]
 %w[baseline candidate].each do |role|
  summary=CSV.read(o+'/'+role+'.kernel.tsv',headers:true,col_sep:"\t").first
  rows=CSV.read(o+'/'+role+'.rss.tsv',headers:true,col_sep:"\t")
  raise 'status/sample count '+role unless summary['exit_status']=='0' && rows.size>0 && rows.size==Integer(summary['samples'])
  raise 'periodic maximum '+role unless rows.map { |r| Integer(r['root_rss_bytes']) }.max==Integer(summary['sampled_peak_rss_bytes'])
  raise 'non-monotonic peak '+role unless rows.each_cons(2).all? { |a,b| Integer(a['root_kernel_peak_rss_bytes'])<=Integer(b['root_kernel_peak_rss_bytes']) }
  csv << [role,*%w[kernel_peak_rss_bytes sampled_peak_rss_bytes kernel_peak_footprint_bytes samples].map { |k| summary[k] }]
 end
end
CHECK
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
printf 'Separate native-root programme observations use freshly calibrated unchanged observer, exact original input/image identities and full byte-validation output. Kernel/periodic/physical measurements are distinct from timed-wrapper peak RSS and from heap bytes.\n' > "$out/DONE"
