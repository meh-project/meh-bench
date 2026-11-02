require 'digest'; require 'fileutils'; require 'open3'
b=File.expand_path(__dir__); main=File.expand_path('../../..',b)
old=File.expand_path('../arm64-cpu-after-declared-names',b)
a=main+'/bench/selfhost/results/arm64-cpu-after-declared-names-2026-10-22/evidence.tar.gz'
raise 'prior CPU archive' unless Digest::SHA256.file(a).hexdigest=='fcbb992814804963a61e13a52dc69343bc7ac1756e30b432a7087f809611f6ab'
def capture(*args)
 s,e,v=Open3.capture3(*args); raise e unless v.success?; s
end
rel=old.delete_prefix(main+'/')
records=capture('tar','-xOf',a,rel+'/payload.sha256').lines.map { |l| h,p=l.chomp.split('  ',2); [p,h] }.to_h
names=%w[read-profile.rb callers.rb controls.rb probe.c record.sh]
names.each do |name|
 raise 'reader/control identity '+name unless Digest::SHA256.file(old+'/'+name).hexdigest==records.fetch(rel+'/'+name)
 FileUtils.cp(old+'/'+name,b+'/'+name)
end
File.write(b+'/reused-tools.sha256',names.map { |p| records.fetch(rel+'/'+p)+'  '+old+'/'+p+"\n" }.join)
s=File.read(b+'/record.sh').gsub('arm64-cpu-after-declared-names','arm64-cpu-after-multiple-returns').sub('200000000','125000000')
File.write(b+'/record.sh',s)
producer=main+'/.bench-work/evidence/arm64-string-result-accumulators/mehc-optimised'
raise 'accepted producer' unless Digest::SHA256.file(producer).hexdigest=='8178c9c4adef274488329a319dc30f70a4a771481d58d0e2649177ad12bb0b43'
worktree=main+'/.bench-work/worktrees/arm64-string-result-accumulators'
paths=capture('git','-C',main,'ls-files','-z','mehc','stdlib','scripts').split("\0")
paths.each { |p| raise 'source match '+p unless Digest::SHA256.file(main+'/'+p).hexdigest==Digest::SHA256.file(worktree+'/'+p).hexdigest }
File.link(producer,b+'/producer/mehc')
File.write(b+'/policy',"Source main39b90b6f; complete compiler/library/scripts content equals validated ee35ed0a. Reuse accepted static normal-runtime unstripped balanced generic/neon producer8178c9c4. Full-runtime fixed-output compiler workload with own warmed cache, one worker/shard. Fresh native recurrence checksum/caller/idle and ten reader controls precede compiler recording; close source/tool/producer/revision/status identities. Prior complete CPU payload67162526B including caches/outputs/trace/XML, so125MB initial reserve plus60MB per-export guard bounds this identical workload under3GB. No heap or throughput inference from profile weights. No source/runtime/ABI changes.\n")
puts 'Authenticated CPU reader/probe/controller reused and accepted producer/source content matched.'
