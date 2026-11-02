require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);old=File.expand_path('../arm64-cpu-after-encl3',b)
a=old+'/evidence.tar.gz'
raise 'observer archive identity' unless Digest::SHA256.file(a).hexdigest=='20cdc962d76d5146a96ee127880b9c7935b26a654d8e1fded2cf4cf134ada0bc'
s,e,r=Open3.capture3('tar','-xOf',a,'payload.sha256');raise e unless r.success?
records=s.lines.map{|l|h,p=l.chomp.split('  ',2);[p,h]}.to_h
FileUtils.mkdir_p(b+'/memory/tool')
%w[observe.c observe controls.rb process-memory.awk observer-test.sh].each do |name|
 rel='memory/tool/'+name;source=old+'/'+rel
 raise 'observer input changed '+name unless Digest::SHA256.file(source).hexdigest==records.fetch(rel)
 FileUtils.cp(source,b+'/'+rel)
end
# Restore the three-pair cache snapshot, before the unrelated file-read builds
# introduced a second runtime key. Its workload/runtime objects match all seven
# pairs; primary output is forced and the manifest pins incidental metadata too.
main=File.expand_path('../../..',b)
report=main+'/bench/selfhost/results/arm64-string-result-accumulators-2026-10-22'
archive=report+'/screen-evidence.tar.gz'
raise 'cache archive identity' unless Digest::SHA256.file(archive).hexdigest=='691141891afd05122d97469db30081e9520920273c839314845569e3865f4d47'
manifest=b+'/screen-payload.sha256'
s,e,v=Open3.capture3('tar','-xOf',archive,manifest.delete_prefix(main+'/')); raise e unless v.success?
raise 'cache manifest identity' unless s==File.binread(manifest)
cache_records=s.lines.map { |l| h,p=l.chomp.split('  ',2); [p,h] }.to_h.select { |p,h| %w[baseline candidate].any? { |role| p.start_with?(b.delete_prefix(main+'/')+'/compiler-pairs/cache-'+role+'/') } }
raise 'empty cache selection' unless cache_records.size>10
%w[baseline candidate].each { |role| raise 'cache already exists' if File.exist?(b+'/compiler-pairs/cache-'+role) }
s,e,v=Open3.capture3('du','-sk',main+'/.bench-work'); raise e unless v.success?
raise 'cache restoration reserve' unless s.split.first.to_i*1024+40_000_000<3_000_000_000
list=b+'/memory/restored-cache-paths.list'; File.write(list,cache_records.keys.join("\n")+"\n")
raise 'cache restoration' unless system('tar','-xzf',archive,'-C',main,'-T',list)
cache_records.each { |p,h| raise 'restored cache '+p unless Digest::SHA256.file(main+'/'+p).hexdigest==h }
File.write(b+'/memory/restored-cache.sha256',cache_records.map { |p,h| h+'  '+main+'/'+p+"\n" }.join)
source=File.read(File.expand_path('../arm64-declared-names/memory.sh',b)).gsub('arm64-declared-names','arm64-string-result-accumulators').sub('150000000','100000000').sub('TMPDIR=$base/compare-tmp','TMPDIR=$base/tmp').sub('$base/compiler-pairs/golden.sha256','$base/compiler-pairs/golden-$role.sha256')
source=source.sub('# earlier identical diagnostics needed far less than this 200 MB reserve.','# prior identical diagnostics and this build use less than the 100 MB reserve.')
File.write(b+'/memory.sh',source)
source=File.read(File.expand_path('../arm64-declared-names/summarise-resources.rb',b)).gsub('arm64-declared-names','arm64-string-result-accumulators').sub('statement_entry_frame_bytes]','statement_entry_frame_bytes private_use_entry_frame_bytes]').sub('%w[buildDarwinArm64 arm64EmitStatementSequence]','%w[buildDarwinArm64 arm64EmitStatementSequence arm64PrivateStringUse]')
File.write(b+'/summarise-resources.rb',source)
FileUtils.cp(File.expand_path('../arm64-declared-names/phase-memory-by-target.rb',b),b+'/phase-memory-by-target.rb')
puts 'Authenticated observer copied and original comparison-only warm caches restored; profile output identities remain role-specific.'
