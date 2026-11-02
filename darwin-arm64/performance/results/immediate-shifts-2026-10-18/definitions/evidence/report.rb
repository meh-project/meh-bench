require 'csv'
r=File.dirname(__FILE__)
def median(v); v.sort[v.length/2]; end
prefix=ENV.fetch('RESULT','confirmed'); rounds=Integer(ENV.fetch('ROUNDS','75'))
rows=CSV.read("#{r}/#{prefix}-samples.tsv",headers:true,col_sep:"\t")
[['baseline','candidate'],['baseline','control'],['control','candidate']].each do |a,b|
 random=Random.new(20261018)
 File.open("#{r}/#{prefix}-#{a}-#{b}-paired.tsv",'w') do |file|
  file.puts "input\tbaseline_ns\tcandidate_ns\tmedian_change_percent\tpaired_median_percent\tpaired_low95_percent\tpaired_high95_percent\tcandidate_faster_pairs\tpairs\tbaseline_rss\tcandidate_rss"
  rows.group_by { |x| x['input'] }.each do |input,data|
   pairs=data.group_by { |x|x['round'] }.values.map do |x|
    abort 'incomplete cohort' unless x.length==3
    [a,b].map { |v|x.find { |x|x['variant']==v }['ns'].to_i }
   end
   abort 'wrong repeat count' unless pairs.length==rounds
   changes=pairs.map { |x,y|(y-x)*100.0/x }
   boots=Array.new(10000) { median(Array.new(rounds) { changes[random.rand(rounds)] }) }.sort
   first,last=median(pairs.map(&:first)),median(pairs.map(&:last))
   rss=[a,b].map { |v|median(data.select { |x|x['variant']==v }.map { |x|x['rss_bytes'].to_i }) }
   file.puts [input,first,last,(last-first)*100.0/first,median(changes),boots[250],boots[9749],pairs.count { |x,y| y<x },rounds,*rss].map { |v|v.is_a?(Float) ? format('%.4f',v):v }.join("\t")
  end
 end
end
