require 'csv'
work = ARGV.fetch(0)
affected = []
%w[first second].each do |set|
 rows=CSV.read("#{work}/#{set}/summary.tsv",headers:true,col_sep:"\t")
 rows.group_by{|r|[r['workload'],r['workers']]}.each do |key, group|
  c=group.find{|r|r['variant']=='control'}; n=group.find{|r|r['variant']=='candidate'}
  affected << key.join(':') if %w[median_ns p95_ns peak_rss_bytes].any?{|k| n[k].to_f/c[k].to_f > 1.05}
 end
end
puts affected.uniq.join(',')
