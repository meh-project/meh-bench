require 'csv'
out=File.dirname(__FILE__)
rows=CSV.read(out+'/fourth-confirmation/samples.tsv',headers:true,col_sep:"\t").map(&:to_h)
keys=%w[fixture count family workers]
CSV.open(out+'/fourth-confirmation/summary.tsv','w',col_sep:"\t") do |csv|
 csv << keys+%w[baseline_ms candidate_ms change_percent baseline_peak_rss_KiB candidate_peak_rss_KiB]
 rows.group_by { |r| keys.map { |k| r.fetch(k) } }.sort.each do |key,rs|
  values={}
  %w[baseline candidate4].each do |v|
   a=rs.select { |r| r['variant']==v }
   raise 'incomplete pilot' unless a.size==11
   values[v]=[a.map { |r| Integer(r['elapsed_ns']) }.sort[5]/1e6,a.map { |r| Integer(r['peak_rss_bytes']) }.sort[5]/1024.0]
  end
  b=values['baseline']; c=values['candidate4']
  csv << key+[format('%.3f',b[0]),format('%.3f',c[0]),format('%.2f',(c[0]/b[0]-1)*100),b[1],c[1]]
 end
end
