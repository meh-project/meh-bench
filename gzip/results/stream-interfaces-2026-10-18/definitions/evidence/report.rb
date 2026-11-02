require 'csv'
root=File.dirname(__FILE__)
def median(v); v.sort[v.length/2]; end
prefix=ENV.fetch('RESULT','confirmed')
rounds=Integer(ENV.fetch('ROUNDS','75'))
rows=CSV.read(root+'/'+prefix+'-samples.tsv',headers:true,col_sep:"\t")
random=Random.new(20261018)
File.open(root+'/'+prefix+'-summary.tsv','w') do |f|
 f.puts "input\tvariant\tmedian_ns\tp95_ns\tmedian_rss\tsource_calls\tsource_bytes\tpaired_median_percent\tpaired_low95_percent\tpaired_high95_percent"
 rows.group_by { |r| r['input'] }.each do |input,data|
  groups=data.group_by { |r| r['variant'] }
  base=groups.fetch('file').sort_by { |r| r['round'].to_i }
  groups.each do |v,samples|
   abort 'wrong count' unless samples.length==rounds
   samples=samples.sort_by { |r| r['round'].to_i }
   changes=samples.zip(base).map { |a,b| (a['ns'].to_i-b['ns'].to_i)*100.0/b['ns'].to_i }
   boots=Array.new(10000) { median(Array.new(rounds) { changes[random.rand(rounds)] }) }.sort
   ns=samples.map { |r| r['ns'].to_i }.sort
   rss=samples.map { |r| r['rss_bytes'].to_i }
   counts=%w[source_calls source_bytes].map { |k| samples.map { |r| r[k].to_i }.uniq.sort.join(',') }
   f.puts [input,v,median(ns),ns[(rounds*0.95).ceil-1],median(rss),*counts,median(changes),boots[250],boots[9749]].map { |a| a.is_a?(Float) ? format('%.4f',a) : a }.join("\t")
  end
 end
end
if File.file?(root+'/comparison-samples.tsv')
 rows=CSV.read(root+'/comparison-samples.tsv',headers:true,col_sep:"\t")
 File.open(root+'/comparison-summary.tsv','w') do |f|
  f.puts "input\tmeh_ns\tgo_ns\tzlib_ns\tmeh_rss\tgo_rss\tzlib_rss"
  rows.group_by { |r| r['input'] }.each do |input,data|
   times=%w[meh go zlib].map { |v| median(data.select { |r| r['variant']==v }.map { |r| r['ns'].to_i }) }
   rss=%w[meh go zlib].map { |v| median(data.select { |r| r['variant']==v }.map { |r| r['rss_bytes'].to_i }) }
   f.puts [input,*times,*rss].join("\t")
  end
 end
end
