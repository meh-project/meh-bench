require 'csv'
root=ARGV.fetch(0)
def percentile(values,p)
 values.sort.fetch((values.size*p).ceil-1)
end
[['registered',%w[fixture tasks workers variant],11],['routing',%w[family workers warm share_threshold take_batch variant],3]].each do |name,keys,expected|
 rows=CSV.read(root+'/'+name+'/samples.tsv',headers:true,col_sep:"\t").map(&:to_h)
 CSV.open(root+'/'+name+'/summary.tsv','w',col_sep:"\t") do |out|
  extras=name=='routing' ? %w[median_workers_observed median_maximum_inflight_kernels] : []
  out << keys+%w[samples median_ms p95_ms min_ms max_ms median_peak_rss_KiB max_peak_rss_KiB]+extras
  rows.group_by { |r| keys.map { |k| r.fetch(k) } }.sort.each do |key,rs|
   raise 'incomplete group' unless rs.size==expected && rs.map { |r| Integer(r['sample']) }.sort==(1..expected).to_a
   ns=rs.map { |r| Integer(r['elapsed_ns']) }; rss=rs.map { |r| Integer(r['peak_rss_bytes']) }
   stats=[percentile(ns,0.5),percentile(ns,0.95),ns.min,ns.max].map { |v| format('%.3f',v/1_000_000.0) }
   memory=[percentile(rss,0.5),rss.max].map { |v| format('%.3f',v/1024.0) }
   extra=name=='routing' ? %w[workers_observed maximum_inflight_kernels].map { |k| percentile(rs.map { |r| Integer(r[k]) },0.5) } : []
   out << key+[rs.size]+stats+memory+extra
  end
 end
end
