require 'csv';require 'digest';require 'fileutils'
b=File.expand_path(__dir__);r=File.expand_path('../../../bench/selfhost/results/arm64-runtime-input-cache-2026-10-22',b)
rows=CSV.read(b+'/compiler-pairs/samples.tsv',headers:true,col_sep:"\t")
warm=rows.select{|v|v['state']=='warm'}
raise 'seven pairs incomplete' unless warm.size==14
median=lambda{|v|a=v.sort;a[a.size/2]}
pairs=[]
(1..7).each do |i|
 a=warm.find{|v|v['sample']==i.to_s && v['builder']=='baseline'};z=warm.find{|v|v['sample']==i.to_s && v['builder']=='candidate'}
 raise 'missing pair' unless a && z
 pairs << [i,a['wall_s'],z['wall_s'],100*(1-z['wall_s'].to_f/a['wall_s'].to_f),100*(1-z['user_s'].to_f/a['user_s'].to_f),a['peak_rss_bytes'],z['peak_rss_bytes']]
end
CSV.open(b+'/paired.tsv','w',col_sep:"\t"){|f|f << %w[pair baseline_wall_s candidate_wall_s wall_saving_percent user_saving_percent baseline_peak_rss_bytes candidate_peak_rss_bytes];pairs.each{|v|f<<v}}
CSV.open(b+'/summary.tsv','w',col_sep:"\t") do |f|
 f << %w[role samples median_wall_s median_user_s median_system_s median_peak_rss_bytes output_bytes]
 %w[baseline candidate].each do |role|
  v=warm.select{|x|x['builder']==role}
  raise 'output sizes differ' unless v.map{|x|x['executable_bytes']}.uniq==['8973984']
  f << [role,v.size,*%w[wall_s user_s system_s peak_rss_bytes].map{|k|median.call(v.map{|x|Float(x[k])})},8973984]
 end
end
File.write(b+'/summary.log',"Paired median wall saving: #{median.call(pairs.map{|v|v[3]})}%\nPaired median user saving: #{median.call(pairs.map{|v|v[4]})}%\n"+File.read(b+'/summary.tsv'))
%w[paired.tsv summary.tsv summary.log].each{|p|FileUtils.cp(b+'/'+p,r+'/seven-'+p)}
FileUtils.cp(b+'/compiler-pairs/samples.tsv',r+'/seven-samples.tsv')
FileUtils.mkdir_p(r+'/cold-profile')
%w[coverage.tsv top-inclusive.tsv top-self.tsv callers.tsv].each{|p|FileUtils.cp(b+'/cold-profile/analysis/'+p,r+'/cold-profile/'+p)}
FileUtils.cp(b+'/cold-profile/string-analysis/callers.tsv',r+'/cold-profile/string-callers.tsv')
FileUtils.cp(b+'/cold-profile/controls.log',r+'/cold-profile/controls.log')
puts File.read(b+'/summary.log')
