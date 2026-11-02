require 'csv'
root=File.dirname(__FILE__)
prefix=ENV.fetch('SUMMARY_PREFIX','raw-offset-confirmed')
modes=ENV.fetch('SUMMARY_MODES','memory,stream,coroutine,compress').split(',')
abort 'invalid mode selection' if modes.empty? || modes.uniq != modes || (modes-%w[memory stream coroutine compress]).any?
rows=[]
modes.each do |mode|
 groups=%w[baseline-candidate control-candidate baseline-control].map { |pair| CSV.read(root+'/'+prefix+'-'+mode+'-'+pair+'-paired.tsv',headers:true,col_sep:"\t").to_h { |row| [row['input'],row] } }
 groups[0].each do |input,b|
  c=groups[1][input]; bc=groups[2][input]
  positive=[b,c].all? { |r| r['paired_low95_percent'].to_f>0 }
  negative=[b,c].all? { |r| r['paired_high95_percent'].to_f<0 }
  ambiguous_positive=!positive && [b,c].any? { |r| r['paired_median_percent'].to_f>0 || r['median_change_percent'].to_f>0 }
  state=positive ? 'confirmed_loss' : negative ? 'confirmed_gain' : ambiguous_positive ? 'ambiguous_positive' : 'inconclusive_nonpositive'
  vals=[mode,File.basename(input),b['baseline_ns'],c['baseline_ns'],b['candidate_ns'],b['median_change_percent'],c['median_change_percent']]+[b,c,bc].flat_map { |r| %w[paired_median_percent paired_low95_percent paired_high95_percent].map { |key| r[key] } }+[b['baseline_rss'],c['baseline_rss'],b['candidate_rss'],b['candidate_rss'].to_i-b['baseline_rss'].to_i,c['candidate_rss'].to_i-c['baseline_rss'].to_i,state]
  rows << vals
 end
end
headers=%w[mode input baseline_ns control_ns candidate_ns median_B_change_percent median_C_change_percent paired_B_percent B_low95 B_high95 paired_C_percent C_low95 C_high95 BB_control_percent BB_low95 BB_high95 baseline_rss control_rss candidate_rss rss_delta_B rss_delta_C state]
CSV.open(root+'/'+prefix+'-summary.tsv','w',col_sep:"\t") { |f| f << headers; rows.each { |r| f << r } }
modes.each do |mode|
 data=rows.select { |r| r[0]==mode }
 puts mode+': '+data.group_by(&:last).map { |key,group| key+'='+group.length.to_s }.join(', ')
 puts 'median changes vs B range '+data.map { |r| r[5].to_f }.minmax.join('..')+'%; RSS delta range '+data.map { |r| r[19] }.minmax.join('..')
end
puts 'ALL PER-INPUT MEDIAN CHANGES (%):'
rows.each { |r| puts [r[0],r[1],r[5],r[6],r[19],r[20],r.last].join("\t") }
puts 'FOLLOW-UP FLAGS: '
puts headers.join("\t")
rows.select { |r| %w[confirmed_loss ambiguous_positive].include?(r.last) }.each { |r| puts r.join("\t") }
