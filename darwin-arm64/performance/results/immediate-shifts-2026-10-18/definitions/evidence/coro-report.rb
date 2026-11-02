require 'csv'
r=File.dirname(__FILE__)
def median(v); v.sort[v.length/2]; end
rows=CSV.read("#{r}/coroutines-samples.tsv",headers:true,col_sep:"\t")
File.open("#{r}/coroutines-paired.tsv",'w') do |out|
 out.puts "fixture\tworkers\tbaseline_variant\tcandidate_variant\tbaseline_ns\tcandidate_ns\tmedian_change_percent\tpaired_median_percent\tpaired_low95_percent\tpaired_high95_percent\tpairs"
 rows.group_by { |x|[x['fixture'],x['workers']] }.each do |(fixture,workers),data|
  [['baseline','candidate'],['baseline','control'],['control','candidate']].each do |a,b|
   random=Random.new(20261018)
   pairs=data.group_by { |x|x['round'] }.values.map do |x|
    abort 'incomplete round' unless x.length==3
    [a,b].map { |v|x.find { |x|x['variant']==v }['ns'].to_i }
   end
   abort 'wrong repeat count' unless pairs.length==15
   changes=pairs.map { |x,y|(y-x)*100.0/x }
   boots=Array.new(10000) { median(Array.new(15) { changes[random.rand(15)] }) }.sort
   first,last=median(pairs.map(&:first)),median(pairs.map(&:last))
   out.puts [fixture,workers,a,b,first,last,(last-first)*100.0/first,median(changes),boots[250],boots[9749],pairs.length].map { |v|v.is_a?(Float) ? format('%.4f',v):v }.join("\t")
  end
 end
end
