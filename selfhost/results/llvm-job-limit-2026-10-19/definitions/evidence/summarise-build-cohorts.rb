require 'csv'
require 'digest'
base=__dir__
cohorts={'compiler-pairs'=>7,'compiler-confirmation'=>15}
inputs=[File.basename(__FILE__)]
def median(values)
 values=values.sort
 (values[(values.length-1)/2]+values[values.length/2])/2.0
end
def builder_identities(path)
 File.readlines(path,chomp:true).map do |line|
  match=/\A([0-9a-f]{64})\s+(.+)\z/.match(line) or raise "invalid builder identity: #{path}"
  [File.basename(match[2]),match[1]]
 end.sort
end
reference=nil
warm=[]
initial=[]
cohorts.each do |name,count|
 dir=File.join(base,name)
 raise "incomplete cohort: #{name}" unless File.file?(dir+'/DONE')
 %w[builders.sha256 sources.sha256 tools.sha256 tool-environment pipeline output-policy samples.tsv paired-summary.tsv normalised-hashes.tsv DONE].each { |file| inputs << name+'/'+file }
 raise 'unexpected policy' unless File.read(dir+'/pipeline').strip=='neon' && File.read(dir+'/output-policy').strip=='identical'
 identity=[builder_identities(dir+'/builders.sha256'),File.binread(dir+'/sources.sha256'),File.binread(dir+'/tools.sha256'),File.binread(dir+'/tool-environment')]
 reference ||= identity
 raise 'cohorts do not share builder/source/tool/environment identities' unless identity==reference
 rows=CSV.read(dir+'/samples.tsv',headers:true,col_sep:"\t")
 raise 'unexpected observation count' unless rows.length==2*(count+1)
 records=CSV.read(dir+'/normalised-hashes.tsv',headers:true,col_sep:"\t")
 raise 'image hash inventory mismatch' unless records.length==rows.length
 raise 'image hashes differ within cohort' unless records.map { |r| r.fetch('normalised_sha256') }.uniq.length==1
 raise 'invalid image hash' unless records.all? { |r| r.fetch('normalised_sha256').to_s.match?(/\A[0-9a-f]{64}\z/) }
 keys=%w[state sample builder]
 raise 'image/observation tuple mismatch' unless records.map { |r| keys.map { |k| r.fetch(k) } }.sort==rows.map { |r| keys.map { |k| r.fetch(k) } }.sort
 rows.each do |r|
  raise 'unexpected state/builder' unless %w[cold warm].include?(r.fetch('state')) && %w[baseline candidate].include?(r.fetch('builder'))
  raise 'invalid elapsed/RSS/file size' unless Float(r.fetch('wall_s'))>0 && Integer(r.fetch('peak_rss_bytes'))>0 && Integer(r.fetch('executable_bytes'))>0
  logname=[r.fetch('state'),r.fetch('sample'),r.fetch('builder')].join('-')+'.log'
  log=File.read(File.join(dir,logname))
  raise "instrumented ordinary timing log: #{name}/#{logname}" if log.match?(/^MEH_(?:PHASE|METRIC)\b|^meh memory stats:/)
  inputs << name+'/'+logname
 end
 summary=CSV.read(dir+'/paired-summary.tsv',headers:true,col_sep:"\t")
 raise 'summary schema mismatch' unless summary.length==1 && summary[0].fetch('fixture')=='compiler' && Integer(summary[0].fetch('samples'))==count
 s=summary[0]
 cpu=[]
 %w[baseline candidate].each do |builder|
  samples=rows.select { |r| r.fetch('builder')==builder && r.fetch('state')=='warm' }
  raise 'warm pair inventory mismatch' unless samples.map { |r| Integer(r.fetch('sample')) }.sort==(1..count).to_a
  elapsed=median(samples.map { |r| Float(r.fetch('wall_s')) })
  raise 'stale wall summary' unless (elapsed-Float(s.fetch(builder+'_median_s'))).abs<1e-8
  rss=median(samples.map { |r| Integer(r.fetch('peak_rss_bytes')) })
  raise 'stale RSS summary' unless rss==Float(s.fetch(builder+'_median_rss_bytes'))
  cpu += [median(samples.map { |r| Float(r.fetch('user_s')) }),median(samples.map { |r| Float(r.fetch('system_s')) })]
  cold=rows.select { |r| r.fetch('builder')==builder && r.fetch('state')=='cold' }
  raise 'initial observation inventory mismatch' unless cold.length==1 && cold[0].fetch('sample')=='1'
  c=cold[0]
  initial << [name,builder,c.fetch('wall_s'),c.fetch('user_s'),c.fetch('system_s'),c.fetch('peak_rss_bytes'),c.fetch('executable_bytes')]
 end
 warm << [name,count,s.fetch('baseline_median_s'),s.fetch('candidate_median_s'),s.fetch('paired_median_change_pct'),s.fetch('paired_p025_pct'),s.fetch('paired_p975_pct'),s.fetch('baseline_median_rss_bytes'),s.fetch('candidate_median_rss_bytes'),*cpu]
end
CSV.open(base+'/build-cohorts.tsv','w',col_sep:"\t") do |out|
 out << %w[cohort warm_pairs baseline_median_s candidate_median_s paired_median_change_pct paired_p025_pct paired_p975_pct baseline_median_reported_maxrss_bytes candidate_median_reported_maxrss_bytes baseline_median_job_user_s baseline_median_job_system_s candidate_median_job_user_s candidate_median_job_system_s]
 warm.each { |row| out << row }
end
CSV.open(base+'/build-initial-observations.tsv','w',col_sep:"\t") do |out|
 out << %w[cohort builder initial_wall_s initial_job_user_s initial_job_system_s reported_maxrss_bytes executable_bytes]
 initial.each { |row| out << row }
end
File.write(base+'/cohort-summary-inputs.sha256',inputs.sort.map { |rel| "#{Digest::SHA256.file(File.join(base,rel)).hexdigest}  #{rel}\n" }.join)
puts 'Both independent cohorts validated against raw observations and matching source/builder/tool identities; warm and initial records remain separate. RSS labels are timed-job reported maxima; no pooling or causal conclusion is produced.'
