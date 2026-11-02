require 'csv';require 'json';require 'digest';require 'open3';require 'rbconfig';require 'fileutils'
b=File.expand_path(__dir__);o=b+'/micro'
raise 'confirmation preconditions' unless File.file?(o+'/DONE') && !File.exist?(o+'/CONFIRMED')
exe=o+'/program'
cases=JSON.parse(File.read(o+'/cases.json'))
expected_digest=File.read(o+'/program.sha256').split.first
raise 'programme changed' unless Digest::SHA256.file(exe).hexdigest==expected_digest
File.write(o+'/confirmation-observer.sha256',[__FILE__,RbConfig.ruby,'/usr/bin/time','/opt/homebrew/bin/gtimeout'].map { |p| Digest::SHA256.file(p).hexdigest+'  '+File.expand_path(p)+"\n" }.join)
FileUtils.cp(b+'/compiler-pairs/host',o+'/confirmation-host')
File.write(o+'/confirmation-observer-version',RUBY_DESCRIPTION+"\nClock: Process::CLOCK_MONOTONIC nanoseconds around complete spawn/wait; BSD CPU/RSS separately.\n")
ENV.delete('MEH_MEMORY_STATS');ENV.delete('MEH_LEAK');ENV.delete('MEH_PROFILE');ENV.delete('MEH_TRACE_PHASES');ENV['MEHPROCS']='1'
run=lambda do |row,mode,prefix,stats|
 args=[exe,mode,row.fetch('repeats').to_s,row.fetch('from').to_s,row.fetch('hay'),row.fetch('needle'),row.fetch('want').to_s]
 env={'MEH_MEMORY_STATS'=>stats ? '1' : nil}
 command=['/opt/homebrew/bin/gtimeout','-k','5','30']
 command+=['/usr/bin/time','-l','-o',prefix+'.resources'] unless stats
 before=Process.clock_gettime(Process::CLOCK_MONOTONIC,:nanosecond)
 status=system(env,*(command+args),out:prefix+'.stdout',err:prefix+'.stderr')
 elapsed=Process.clock_gettime(Process::CLOCK_MONOTONIC,:nanosecond)-before
 raise 'invalid clock observation' unless elapsed > 0
 raise 'programme failed: '+prefix+' (exit '+$?.exitstatus.to_s+', signal '+$?.termsig.to_s+')' unless status
 raise 'checksum mismatch: '+prefix unless File.read(prefix+'.stdout')==(row.fetch('repeats')*row.fetch('want')).to_s+"\n"
 if stats
  text=File.read(prefix+'.stderr')
  line=text.lines.find { |l| l.start_with?('meh memory stats: raw_allocs=') } or raise 'memory telemetry absent'
  values=line.scan(/([a-z_]+)=(\d+)/).to_h
  [values.fetch('raw_allocs').to_i,values.fetch('raw_frees').to_i]
 else
  raise 'unexpected programme stderr: '+prefix unless File.zero?(prefix+'.stderr')
  text=File.read(prefix+'.resources')
  times=text.match(/([\d.]+)\s+real\s+([\d.]+)\s+user\s+([\d.]+)\s+sys/) or raise 'CPU observations absent'
  rss=text[/([0-9]+)\s+maximum resident set size/,1] or raise 'peak observation absent'
  [elapsed,Float(times[1]),Float(times[2]),Float(times[3]),Integer(rss)]
 end
end
original=File.read(o+'/samples.tsv')
original_hash=Digest::SHA256.hexdigest(original)
selected=cases.select { |row| %w[exact head tail miss].include?(row.fetch('name')) }
short=cases.find { |row| row.fetch('name')=='short-control' }.dup
short['name']='short-control-long';short['repeats']=5000000
File.write(o+'/confirmation-cases.json',JSON.pretty_generate(selected+[short])+"\n")
%w[old new].each { |mode| run.call(short,mode,o+'/prepare-short-long-'+mode,false) }
CSV.open(o+'/confirmation-samples.tsv','w',col_sep:"\t") do |out|
 out << %w[input round variant ns bsd_wall_s user_s system_s peak_rss_bytes]
 [[selected,8..15],[[short],1..15]].each do |group,rounds|
  rounds.each do |sample|
   group.each do |row|
    modes=sample.odd? ? %w[old new] : %w[new old]
    modes.each do |mode|
     values=run.call(row,mode,o+'/confirm-'+sample.to_s+'-'+row.fetch('name')+'-'+mode,false)
     out << [row.fetch('name'),sample,mode=='old' ? 'baseline' : 'candidate',*values]
     out.flush
    end
   end
  end
 end
end
raise 'original observations changed' unless Digest::SHA256.file(o+'/samples.tsv').hexdigest==original_hash
File.write(o+'/combined-samples.tsv',original+File.readlines(o+'/confirmation-samples.tsv').drop(1).join)
stats='/Users/orb/src/meh/bench/gzip/results/overlap-unroll-2026-10-18/definitions/evidence/paired-stats.rb'
raise 'statistics helper changed' unless Digest::SHA256.file(stats).hexdigest=='eee8a5f22f02992b27129744fff1209186744a87fd16b3de2ac0b67da1cc9dd3'
text,errors,status=Open3.capture3('ruby',stats,o+'/combined-samples.tsv','candidate')
raise errors unless status.success?
File.write(o+'/confirmation-summary.tsv',text)
raise 'closing programme changed' unless Digest::SHA256.file(exe).hexdigest==expected_digest
raise 'closing observer changed' unless system('shasum','-a','256','-c',o+'/confirmation-observer.sha256',out:o+'/confirmation-observer-after',err:[:child,:out])
File.write(o+'/CONFIRMED',"Original seven-pair rows preserved byte for byte. Exact/head/tail/miss extended to fifteen pairs; separate 100x-duration short-pattern control has fifteen fresh pairs. Every execution/checksum and closing programme/observer identity passes.\n")
puts text
