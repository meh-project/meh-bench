require 'csv'
root='/tmp/meh-gzip-insert-range-20261018'
def median(a);a.sort[a.size/2];end
def summarise(samples, output, labels)
 rows=CSV.read(samples,headers:true,col_sep:"\t"); groups=rows.group_by{|r|r[0]};random=Random.new(20261018)
 File.open(output,'w') do |f|
  f.puts "input\tbaseline_ns\tcandidate_ns\tmedian_change_percent\tpaired_median_percent\tpaired_low95_percent\tpaired_high95_percent\tcandidate_faster_pairs\tpairs\tbaseline_rss\tcandidate_rss"
  groups.each do |input, data|
   pair=data.group_by{|r|r['round']}.values.map{|values|labels.map{|v|values.find{|r|r['variant']==v}['ns'].to_i}}
   changes=pair.map{|a,b|100.0*(b-a)/a}; n=changes.size
   boots=Array.new(10000){median(Array.new(n){changes[random.rand(n)]})}.sort
   a=pair.map(&:first);b=pair.map(&:last)
   rss=labels.map{|v|median(data.select{|r|r['variant']==v}.map{|r|(r['rss_bytes']||r['rss']).to_i})}
   row=[input,median(a),median(b),100.0*(median(b)-median(a))/median(a),median(changes),boots[250],boots[9749],pair.count{|a,b|b<a},n,*rss]
   f.puts row.map{|v|v.is_a?(Float) ? format('%.4f',v):v}.join("\t")
  end
 end
end
summarise("#{root}/confirmed-samples.tsv","#{root}/paired-summary.tsv",%w[base fast])
summarise("#{root}/control-samples.tsv","#{root}/control-paired-summary.tsv",%w[base fast])
puts File.read("#{root}/paired-summary.tsv")
puts File.read("#{root}/control-paired-summary.tsv")
