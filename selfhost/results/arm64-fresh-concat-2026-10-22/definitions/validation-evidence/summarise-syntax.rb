require 'csv'
b=File.expand_path(__dir__); out=b+'/syntax-runtime'
raise 'incomplete runtime comparison' unless File.file?(out+'/EXTENDED')
rows=CSV.read(out+'/timings.tsv',headers:true,col_sep:"\t")
median=lambda { |a| s=a.sort;(s[(s.size-1)/2]+s[s.size/2])/2.0 }
CSV.open(out+'/summary.tsv','w',col_sep:"\t") do |csv|
 csv << %w[role samples batch_count median_wall_s median_user_s median_system_s median_maxrss_bytes]
 %w[baseline candidate llvm].each do |role|
  r=rows.select { |v|v['backend']==role }
  raise 'role sample inventory' unless r.size==15
  csv << [role,r.size,5,*%w[wall_s_per_run user_s_per_run system_s_per_run maxrss_bytes].map { |k|median.call(r.map { |v|Float(v[k]) }) }]
 end
end
pairs=rows.group_by { |r|r['sample'] }.map do |n,r|
 old=r.find { |v|v['backend']=='baseline' }; now=r.find { |v|v['backend']=='candidate' }
 a=Float(old['wall_s_per_run']); c=Float(now['wall_s_per_run'])
 [n,a,c,100*(a-c)/a]
end
CSV.open(out+'/paired.tsv','w',col_sep:"\t") do |csv|
 csv << %w[sample baseline_wall_s candidate_wall_s saving_percent]
 pairs.each { |r|csv << r }
end
puts 'Paired median wall saving: '+median.call(pairs.map(&:last)).to_s+'%'
puts 'Positive pairs: '+pairs.count { |r|r.last>0 }.to_s+'/15'
puts File.read(out+'/summary.tsv')
