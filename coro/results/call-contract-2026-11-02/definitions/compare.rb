require 'csv'
work = ARGV.fetch(0)
puts "set\tworkload\tworkers\tcontrol_ms\tcandidate_ms\tmedian_change_pct\tp95_change_pct\trss_change_pct\tllvm_ms"
%w[first second].each do |set|
 rows=CSV.read("#{work}/#{set}/summary.tsv",headers:true,col_sep:"\t")
 rows.group_by{|r|[r['workload'],r['workers']]}.each do |key, group|
  c=group.find{|r|r['variant']=='control'}; n=group.find{|r|r['variant']=='candidate'}; l=group.find{|r|r['variant']=='llvm'}
  changes=%w[median_ns p95_ns peak_rss_bytes].map{|k| (n[k].to_f/c[k].to_f-1)*100}
  puts ([set]+key+[c['median_ns'].to_f/1e6,n['median_ns'].to_f/1e6]+changes+[l['median_ns'].to_f/1e6]).map{|x| x.is_a?(Float) ? format('%.3f',x) : x}.join("\t")
 end
end
