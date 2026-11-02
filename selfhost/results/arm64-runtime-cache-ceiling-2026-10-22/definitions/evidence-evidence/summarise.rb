require 'csv'; require 'digest'
b=File.expand_path(__dir__)
raise 'incomplete profile' unless File.file?(b+'/profile/DONE')
rows=CSV.read(b+'/screen/samples.tsv',headers:true,col_sep:"\t").select{|v|v['state']=='warm'}
CSV.open(b+'/paired.tsv','w',col_sep:"\t") do |out|
 out << %w[pair baseline_wall_s ceiling_wall_s wall_saving_percent user_saving_percent baseline_peak_rss_bytes ceiling_peak_rss_bytes]
 (1..3).each do |i|
  a=rows.find{|v|v['sample']==i.to_s && v['builder']=='baseline'};z=rows.find{|v|v['sample']==i.to_s && v['builder']=='candidate'}
  out << [i,a['wall_s'],z['wall_s'],100*(1-z['wall_s'].to_f/a['wall_s'].to_f),100*(1-z['user_s'].to_f/a['user_s'].to_f),a['peak_rss_bytes'],z['peak_rss_bytes']]
 end
end
CSV.open(b+'/resources.tsv','w',col_sep:"\t") do |out|
 out << %w[role kernel_peak_rss_bytes periodic_peak_rss_bytes kernel_peak_footprint_bytes samples runtime_frontend_span_ms]
 %w[baseline candidate].each do |role|
  dir=b+'/profile/'+role
  record=CSV.read(dir+'/kernel-peak.tsv',headers:true,col_sep:"\t").first
  raise 'profile failed' unless record['exit_status']=='0'
  rows=CSV.read(dir+'/kernel-rss.tsv',headers:true,col_sep:"\t")
  raise 'sample count' unless rows.size==Integer(record['samples'])
  raise 'nonmonotonic kernel peaks' unless rows.each_cons(2).all?{|a,z|Integer(a['root_kernel_peak_rss_bytes'])<=Integer(z['root_kernel_peak_rss_bytes'])}
  raise 'periodic peak' unless rows.map{|v|Integer(v['root_rss_bytes'])}.max==Integer(record['sampled_peak_rss_bytes'])
  lines=File.readlines(dir+'/build.stderr')
  start=lines.find{|l|l.match(/MEH_PHASE BEGIN \d+ms \S+\/meh_runtime_static\.meh source-load/)}
  finish=lines.find{|l|l.match(/MEH_PHASE END \d+ms \d+ms ok \S+\/meh_runtime_static\.meh analyse/)}
  span=0
  if start || finish
   raise 'missing runtime endpoint' unless start && finish
   span=Integer(finish.split[2].delete_suffix('ms'))-Integer(start.split[2].delete_suffix('ms'))
  end
  out << [role,record['kernel_peak_rss_bytes'],record['sampled_peak_rss_bytes'],record['kernel_peak_footprint_bytes'],record['samples'],span]
 end
end
puts File.read(b+'/paired.tsv'); puts File.read(b+'/resources.tsv')
