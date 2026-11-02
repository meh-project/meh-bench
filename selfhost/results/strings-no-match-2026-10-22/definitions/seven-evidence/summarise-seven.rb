require 'csv';require 'digest';require 'fileutils';require 'open3'
b=File.expand_path(__dir__);root=File.expand_path('../../..',b)
r=root+'/bench/selfhost/results/strings-no-match-2026-10-22'
raise 'seven pairs incomplete' unless File.file?(b+'/SEVEN-DONE')
FileUtils.cp(b+'/compiler-pairs/samples.tsv',r+'/compiler-seven-samples.tsv')
rows=CSV.read(r+'/compiler-seven-samples.tsv',headers:true,col_sep:"\t").select { |row| row['state']=='warm' }
raise 'compiler gate shape' unless rows.size==14
CSV.open(b+'/compiler-paired-input.tsv','w',col_sep:"\t") do |out|
 out << %w[input round variant ns]
 rows.each { |row| %w[wall_s user_s system_s peak_rss_bytes].each { |m| out << [m,row['sample'],row['builder'],row[m]] } }
end
stats=root+'/bench/gzip/results/overlap-unroll-2026-10-18/definitions/evidence/paired-stats.rb'
raise 'statistics identity' unless Digest::SHA256.file(stats).hexdigest=='eee8a5f22f02992b27129744fff1209186744a87fd16b3de2ac0b67da1cc9dd3'
text,errors,status=Open3.capture3('ruby',stats,b+'/compiler-paired-input.tsv','candidate')
raise errors unless status.success?
File.write(r+'/compiler-seven-paired.tsv',text)
median=lambda { |v| v.sort[v.size/2] }
CSV.open(r+'/compiler-seven-summary.tsv','w',col_sep:"\t") do |out|
 out << %w[role samples median_wall_s median_user_s median_system_s median_peak_rss_bytes executable_bytes]
 %w[baseline candidate].each do |role|
  selected=rows.select { |row| row['builder']==role }
  raise 'output size changed' unless selected.map { |row| row['executable_bytes'] }.uniq==['8973984']
  out << [role,selected.size,*%w[wall_s user_s system_s peak_rss_bytes].map { |m| median.call(selected.map { |row| Float(row[m]) }) },8973984]
 end
end
puts text
puts File.read(r+'/compiler-seven-summary.tsv')
