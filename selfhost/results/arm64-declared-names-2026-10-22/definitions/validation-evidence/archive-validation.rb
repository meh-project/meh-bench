require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);main=File.expand_path('../../..',b);r=main+'/bench/selfhost/results/arm64-declared-names-2026-10-22'
raise 'gates incomplete' unless %w[extra-checks/DONE programmes/DONE programmes-baseline/DONE memory/DONE resources-DONE].all?{|p|File.file?(b+'/'+p)}
cache=main+'/.bench-work/evidence/arm64-local-list-stores/programmes/build-cache'
library=main+'/.bench-work/worktrees/arm64-local-list-stores'
dirs=%w[extra-checks programmes programmes-baseline memory].map{|p|b+'/'+p}+[cache,library,b+'/compiler-pairs/cache-baseline',b+'/compiler-pairs/cache-candidate']
raise 'payload directory absent' unless dirs.all?{|p|File.directory?(p)}
manifest=b+'/validation-payload.sha256'
files=Dir.glob(b+'/*').select{|p|File.file?(p) && p!=manifest}+dirs.flat_map{|d|Dir.glob(d+'/**/*',File::FNM_DOTMATCH).select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file?}}
records=files.uniq.sort.map{|p|[p.delete_prefix(main+'/'),File.size(p),Digest::SHA256.file(p).hexdigest]}
File.write(manifest,records.map{|p,z,h|h+'  '+p+"\n"}.join)
records << [manifest.delete_prefix(main+'/'),File.size(manifest),Digest::SHA256.file(manifest).hexdigest]
list=r+'/validation-payload.list';File.write(list,records.map(&:first).join("\n")+"\n")
s,e,v=Open3.capture3('du','-sk',main+'/.bench-work');raise e unless v.success?
raise 'restoration reserve' unless s.split.first.to_i*1024+records.sum{|p,z,h|z}+20_000_000<3_000_000_000
archive=r+'/validation-evidence.tar.gz';raise 'archive exists' if File.exist?(archive)
raise 'archive failed' unless system('tar','-czf',archive,'-C',main,'-T',list)
raise 'gzip failed' unless system('gzip','-t',archive)
check=main+'/.bench-work/evidence/arm64-declared-names-validation-check';raise 'check exists' if File.exist?(check)
FileUtils.mkdir(check);raise 'extraction failed' unless system('tar','-xzf',archive,'-C',check)
File.open(r+'/validation-archive-check.log','w') do |log|
 records.each{|p,z,h|f=check+'/'+p;raise 'extraction '+p unless File.size(f)==z && Digest::SHA256.file(f).hexdigest==h;log.puts p+': OK'}
 actual=Dir.glob(check+'/**/*',File::FNM_DOTMATCH).select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file?}.map{|p|p.delete_prefix(check+'/')}.sort
 raise 'inventory mismatch' unless actual==records.map(&:first).sort
end
records.each{|p,z,h|raise 'closing '+p unless File.size(main+'/'+p)==z && Digest::SHA256.file(main+'/'+p).hexdigest==h}
File.open(r+'/SHA256SUMS','a'){|f|f.puts Digest::SHA256.file(archive).hexdigest+'  validation-evidence.tar.gz'}
FileUtils.rm_r(check)
retire=[cache,library,b+'/compiler-pairs/cache-baseline',b+'/compiler-pairs/cache-candidate',b+'/memory/baseline/output',b+'/memory/candidate/output']
File.write(b+'/validation-retired-paths.txt',retire.join("\n")+"\n")
retire.each{|p|raise 'retirement absent '+p unless File.exist?(p);File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p)}
puts "Independent complete extraction/inventory/size/SHA and closing original checks passed (#{records.size} files). Retired only listed completed caches, restored library and duplicate resource outputs. Producers, normal third and raw observations retained."
puts Digest::SHA256.file(archive).hexdigest+'  validation-evidence.tar.gz'
