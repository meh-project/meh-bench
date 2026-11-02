require 'csv'
root=File.dirname(__FILE__)
def median(values); values.sort[values.length/2]; end
prefix=ENV.fetch('RESULT','confirmed')
rounds=Integer(ENV.fetch('ROUNDS','75'))
rows=CSV.read("#{root}/#{prefix}-samples.tsv",headers:true,col_sep:"\t")
abort 'empty samples' if rows.empty?
abort 'rounds must be positive' unless rounds > 0
[['baseline','candidate'],['baseline','control'],['control','candidate']].each do |a,b|
 random=Random.new(20261018)
 File.open("#{root}/#{prefix}-#{a}-#{b}-paired.tsv",'w') do |file|
  file.puts "input\tbaseline_ns\tcandidate_ns\tmedian_change_percent\tpaired_median_percent\tpaired_low95_percent\tpaired_high95_percent\tcandidate_faster_pairs\tpairs\tbaseline_rss\tcandidate_rss"
  rows.group_by { |r| r['input'] }.each do |input,data|
   cohorts=data.group_by { |r| r['round'] }
   abort 'unexpected round identifiers' unless cohorts.keys.sort == (0...rounds).map(&:to_s).sort
   pairs=cohorts.values.map do |r|
    abort 'incomplete cohort' unless r.map { |x| x['variant'] }.sort == %w[baseline candidate control]
    [a,b].map { |v| r.find { |x| x['variant']==v }['ns'].to_i }
   end
   abort 'wrong round count' unless pairs.length==rounds
   changes=pairs.map { |x,y| (y-x)*100.0/x }
   boots=Array.new(10000) { median(Array.new(changes.length) { changes[random.rand(changes.length)] }) }.sort
   first=median(pairs.map(&:first)); last=median(pairs.map(&:last))
   rss=[a,b].map { |v| median(data.select { |r| r['variant']==v }.map { |r| r['rss_bytes'].to_i }) }
   file.puts [input,first,last,(last-first)*100.0/first,median(changes),boots[250],boots[9749],pairs.count { |x,y| y<x },pairs.length,*rss].map { |v| v.is_a?(Float) ? format('%.4f',v):v }.join("\t")
  end
 end
end
