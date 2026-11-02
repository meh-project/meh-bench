require 'csv'
base=ARGV.fetch(0,File.dirname(__FILE__))
Dir.glob(base+'/*/samples.tsv').sort.each do |file|
 rows=CSV.read(file,headers:true,col_sep:"\t").map(&:to_h)
 keys=%w[fixture count family workers variant]
 CSV.open(File.join(File.dirname(file),'distributions.tsv'),'w',col_sep:"\t") do |out|
  out << keys+%w[samples median_ms p95_ms min_ms max_ms median_peak_rss_KiB max_peak_rss_KiB]
  rows.group_by { |r| keys.map { |k| r.fetch(k) } }.sort.each do |key,rs|
   ns=rs.map { |r| Integer(r.fetch('elapsed_ns')) }.sort
   rss=rs.map { |r| Integer(r.fetch('peak_rss_bytes')) }.sort
   median=(ns.size-1)/2; tail=(ns.size*0.95).ceil-1
   out << key+[rs.size]+[ns[median],ns[tail],ns.first,ns.last].map { |v| format('%.3f',v/1e6) }+[rss[median],rss.last].map { |v| format('%.3f',v/1024.0) }
  end
 end
end
