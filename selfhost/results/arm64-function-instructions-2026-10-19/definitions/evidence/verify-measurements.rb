require 'csv'
require 'digest'
base=__dir__
dir=base+'/seven-pairs'
raise 'cohort incomplete' unless File.file?(base+'/MEASURED') && File.file?(dir+'/DONE')
rows=CSV.read(dir+'/samples.tsv',headers:true,col_sep:"\t")
raise 'expected two initial and fourteen warm observations' unless rows.length==16
keys=%w[state sample builder]
expected=[]
%w[baseline candidate].each do |builder|
 expected << ['cold','1',builder]
 (1..7).each { |sample| expected << ['warm',sample.to_s,builder] }
end
raise 'observation inventory mismatch' unless rows.map { |r| keys.map { |key| r.fetch(key) } }.sort==expected.sort
records=CSV.read(dir+'/normalised-hashes.tsv',headers:true,col_sep:"\t")
raise 'image inventory mismatch' unless records.map { |r| keys.map { |key| r.fetch(key) } }.sort==expected.sort
hashes=records.map { |r| r.fetch('normalised_sha256') }.uniq
raise 'image identity failed' unless hashes.length==1 && hashes[0].match?(/\A[0-9a-f]{64}\z/)
raise 'incorrect policy' unless File.read(dir+'/pipeline').strip=='neon' && File.read(dir+'/output-policy').strip=='identical'
inputs=%w[MEASURED paired-summary.tsv preparation/builders.sha256 seven-pairs/samples.tsv seven-pairs/normalised-hashes.tsv seven-pairs/DONE]
rows.each do |row|
 prefix=keys.map { |key| row.fetch(key) }.join('-')
 raw=File.read(dir+'/'+prefix+'.resources')
 times=/^\s*([0-9.]+)\s+real\s+([0-9.]+)\s+user\s+([0-9.]+)\s+sys\s*$/.match(raw) or raise 'missing raw times'
 rss=/^\s*([0-9]+)\s+maximum resident set size\s*$/.match(raw) or raise 'missing raw RSS'
 %w[wall_s user_s system_s].each_with_index { |field,i| raise 'raw time/table mismatch' unless Float(row.fetch(field))==Float(times[i+1]) }
 raise 'raw RSS/table mismatch' unless Integer(row.fetch('peak_rss_bytes'))==Integer(rss[1])
 raise 'executable size mismatch' unless Integer(row.fetch('executable_bytes'))==File.size(dir+'/outputs/'+row.fetch('builder'))
 log=File.read(dir+'/'+prefix+'.log')
 raise 'instrumented throughput log' if log.match?(/^MEH_(?:PHASE|METRIC)\b|^meh memory stats:/)
 %w[resources log].each { |ext| inputs << 'seven-pairs/'+prefix+'.'+ext }
end
def median(values)
 sorted=values.sort
 (sorted[(sorted.length-1)/2]+sorted[sorted.length/2])/2.0
end
summaries=CSV.read(base+'/paired-summary.tsv',headers:true,col_sep:"\t")
raise 'summary inventory mismatch' unless summaries.length==1
s=summaries[0]
raise 'summary sample count mismatch' unless s.fetch('fixture')=='compiler' && Integer(s.fetch('samples'))==7
%w[baseline candidate].each do |builder|
 warm=rows.select { |r| r.fetch('builder')==builder && r.fetch('state')=='warm' }
 %w[wall_s peak_rss_bytes].each do |field|
  summary_field=builder+(field=='wall_s' ? '_median_s' : '_median_rss_bytes')
  raise 'stale median' unless (median(warm.map { |r| Float(r.fetch(field)) })-Float(s.fetch(summary_field))).abs<1e-8
 end
end
changes=(1..7).map do |sample|
 pair=rows.select { |r| r.fetch('state')=='warm' && r.fetch('sample')==sample.to_s }
 b=pair.find { |r| r.fetch('builder')=='baseline' }
 c=pair.find { |r| r.fetch('builder')=='candidate' }
 (Float(c.fetch('wall_s'))/Float(b.fetch('wall_s'))-1)*100
end
raise 'stale paired median' unless (median(changes)-Float(s.fetch('paired_median_change_pct'))).abs<1e-8
lower=Float(s.fetch('paired_p025_pct')); upper=Float(s.fetch('paired_p975_pct'))
raise 'invalid bootstrap bounds' unless changes.min<=lower && lower<=median(changes) && median(changes)<=upper && upper<=changes.max
%w[baseline candidate].each do |builder|
 name=builder=='baseline' ? 'predecessor' : 'mehc'
 raise 'producer copy differs' unless Digest::SHA256.file(dir+'/builders/'+builder).hexdigest==Digest::SHA256.file(base+'/preparation/bin/'+name).hexdigest
end
File.write(base+'/measurement-verification-inputs.sha256',inputs.sort.map { |rel| "#{Digest::SHA256.file(base+'/'+rel).hexdigest}  #{rel}\n" }.join)
File.write(base+'/measurement-verification.txt',"All16 raw time/RSS observations, exact image inventory, producer copies, seven-pair summaries and uninstrumented logs verified. Initial observations remain separate. Normalised compiler output SHA256 #{hashes[0]}. No causal or heap-volume inference from this verifier.\n")
puts File.read(base+'/measurement-verification.txt')
