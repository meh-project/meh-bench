#!/usr/bin/env bash
set -euo pipefail
main=/Users/orb/src/meh
base=$main/.bench-work/evidence/arm64-fresh-concat
out=$base/programme-memory
observer=$base/memory/tool/observe
[[ -f $base/memory/DONE && -f $base/capacity/DONE && -f $base/syntax-runtime/EXTENDED && ! -e $out ]] || exit 1
(( $(du -sk "$main/.bench-work" | awk '{print $1}') * 1024 + 50000000 < 3000000000 )) || exit 1
mkdir "$out"
shasum -a 256 "$base/programme-memory.sh" "$observer" "$base/memory/tool/observe.c" "$base/syntax-runtime/baseline" "$base/syntax-runtime/candidate" "$base/syntax-runtime/llvm" "$base/capacity/baseline" "$base/capacity/candidate" > "$out/inputs.sha256"
unset MEH_PROFILE MEH_LEAK MEH_MEMORY_STATS MEH_CORO_STATS MEH_CORO_TRACE_OUTPUT MEH_TRACE_PHASES
export MEHPROCS=1
for fixture in syntax-runtime capacity; do
 roles=(baseline candidate)
 [[ $fixture != syntax-runtime ]] || roles+=(llvm)
 for role in "${roles[@]}"; do
  prefix=$out/$fixture-$role
  if ! gtimeout -k 5 60 "$observer" "$prefix.kernel.tsv" "$prefix.rss.tsv" -- "$base/$fixture/$role" > "$prefix.stdout" 2> "$prefix.stderr"; then cat "$prefix.stderr"; exit 1; fi
  cmp "$base/$fixture/$role.stdout" "$prefix.stdout" 2>/dev/null || cmp "$base/$fixture/$role.warm.stdout" "$prefix.stdout"
  [[ ! -s $prefix.stderr ]] || exit 1
  /usr/bin/size -m "$base/$fixture/$role" > "$prefix.sections.txt"
 done
done
ruby - "$out" <<'CHECK'
require 'csv'
out=ARGV[0]
CSV.open(out+'/summary.tsv','w',col_sep:"\t") do |csv|
 csv << %w[fixture role kernel_peak_rss_bytes sampled_peak_rss_bytes kernel_peak_footprint_bytes samples]
 %w[syntax-runtime capacity].each do |fixture|
  roles=fixture=='syntax-runtime' ? %w[baseline candidate llvm] : %w[baseline candidate]
  roles.each do |role|
   p=out+'/'+fixture+'-'+role
   summary=CSV.read(p+'.kernel.tsv',headers:true,col_sep:"\t").first
   rows=CSV.read(p+'.rss.tsv',headers:true,col_sep:"\t")
   raise 'status/sample count '+p unless summary['exit_status']=='0' && rows.size>0 && rows.size==Integer(summary['samples'])
   raise 'periodic maximum '+p unless rows.map { |r|Integer(r['root_rss_bytes']) }.max==Integer(summary['sampled_peak_rss_bytes'])
   raise 'non-monotonic peak '+p unless rows.each_cons(2).all? { |a,b|Integer(a['root_kernel_peak_rss_bytes'])<=Integer(b['root_kernel_peak_rss_bytes']) }
   csv << [fixture,role,*%w[kernel_peak_rss_bytes sampled_peak_rss_bytes kernel_peak_footprint_bytes samples].map { |k|summary[k] }]
  end
 end
end
CHECK
shasum -a 256 -c "$out/inputs.sha256" > "$out/inputs-after"
printf 'Separate native-root observations reuse the freshly calibrated observer and authenticated programme images. Root peak, periodic samples and physical footprint are separate from timed batch/timeout RSS and from logical buffer capacity. No heap-live-byte claim.\n' > "$out/DONE"
