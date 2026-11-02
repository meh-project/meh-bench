require 'csv'
base=File.join(__dir__, 'llc-pairs')
rows=CSV.read(File.join(base,'samples.tsv'),headers:true,col_sep:"\t")
labels={'default'=>'baseline','four'=>'candidate'}
CSV.open(File.join(base,'adapted-pairs.tsv'),'w',col_sep:"\t") do |out|
 out << %w[state sample builder wall_s peak_rss_bytes]
 rows.each { |r| out << [r.fetch('state'),r.fetch('sample'),labels.fetch(r.fetch('jobs')),r.fetch('wall_s'),r.fetch('reported_maxrss_bytes')] }
end
helper=File.join(File.dirname(__dir__),'summarise-pairs.rb')
require 'open3'
summary,status=Open3.capture2('ruby',helper,'compiler',File.join(base,'adapted-pairs.tsv'),'15')
raise 'paired summary failed' unless status.success?
File.write(File.join(base,'summary.tsv'),summary.sub(/^compiler\t/,"llc-stage\t"))
def median(a)
 a=a.sort
 (a[(a.length-1)/2]+a[a.length/2])/2.0
end
CSV.open(File.join(base,'cpu-summary.tsv'),'w',col_sep:"\t") do |out|
 out << %w[jobs warm_samples median_user_s median_system_s median_user_plus_system_s]
 rows.select { |r| r.fetch('state')=='warm' }.group_by { |r| r.fetch('jobs') }.sort.each do |jobs,rs|
  raise 'sample inventory' unless rs.map { |r| Integer(r.fetch('sample')) }.sort==(1..15).to_a
  out << [jobs,rs.length,median(rs.map { |r| Float(r.fetch('user_s')) }),median(rs.map { |r| Float(r.fetch('system_s')) }),median(rs.map { |r| Float(r.fetch('user_s'))+Float(r.fetch('system_s')) })]
 end
end
