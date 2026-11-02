require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);main=File.expand_path('../../..',b)
report=main+'/bench/selfhost/results/arm64-frame-exits-2026-10-22'
raise 'incomplete gates' unless %w[selfhost/DONE extra-checks/DONE programmes/DONE programmes-baseline/DONE].all?{|p|File.file?(b+'/'+p)}
cache=main+'/.bench-work/evidence/arm64-local-list-stores/programmes/build-cache'
library=main+'/.bench-work/worktrees/arm64-local-list-stores'
check=main+'/.bench-work/evidence/arm64-frame-exits-validation-check'
raise 'check exists' if File.exist?(check)
list=report+'/validation-files.list'
manifest=b+'/validation-payload.sha256'
paths=[b,cache,library].flat_map{|d|Dir.glob(d+'/**/*',File::FNM_DOTMATCH)}.select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file? && p!=manifest}.sort
records=paths.map{|p|[p.delete_prefix(main+'/'),File.size(p),Digest::SHA256.file(p).hexdigest]}
File.write(manifest,records.map{|p,z,h|h+'  '+p+"\n"}.join)
records << [manifest.delete_prefix(main+'/'),File.size(manifest),Digest::SHA256.file(manifest).hexdigest]
File.write(list,records.map(&:first).join("\n")+"\n")
capture=lambda{|*args|s,e,r=Open3.capture3(*args);raise e unless r.success?;s}
used=capture.call('du','-sk',main+'/.bench-work').split.first.to_i*1024
raise 'archive check reserve' unless used+records.sum{|p,z,h|z}+20_000_000<3_000_000_000
archive=report+'/validation-evidence.tar.gz'
raise 'archive exists' if File.exist?(archive)
raise 'tar failed' unless system('tar','-czf',archive,'-C',main,'-T',list)
raise 'gzip failed' unless system('gzip','-t',archive)
FileUtils.mkdir(check)
raise 'independent extraction failed' unless system('tar','-xzf',archive,'-C',check)
File.open(report+'/validation-archive-check.log','w') do |log|
 records.each do |p,z,h|
  f=check+'/'+p
  raise 'extraction mismatch '+p unless File.file?(f) && File.size(f)==z && Digest::SHA256.file(f).hexdigest==h
  log.puts p+': OK'
 end
 actual=Dir.glob(check+'/**/*',File::FNM_DOTMATCH).select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file?}.map{|p|p.delete_prefix(check+'/')}.sort
 raise 'complete extraction inventory' unless actual==records.map(&:first).sort
end
records.each{|p,z,h|f=main+'/'+p;raise 'closing original '+p unless File.size(f)==z && Digest::SHA256.file(f).hexdigest==h}
File.open(report+'/SHA256SUMS','a'){|f|f.puts Digest::SHA256.file(archive).hexdigest+'  validation-evidence.tar.gz'}
retire=[cache,library,b+'/selfhost/stages/first-cache',b+'/selfhost/stages/second-cache',b+'/selfhost/stages/third-cache',b+'/selfhost/stages/first',b+'/selfhost/stages/second']
File.write(b+'/validation-retired-paths.txt',retire.join("\n")+"\n")
FileUtils.rm_r(check)
retire.each{|p|File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p)}
puts "Independently extracted and verified #{records.size} files, sizes, SHA-256 and full inventory; closing originals match. Only listed completed caches/old stages/frozen library retired; normal third and all current builders retained."
puts Digest::SHA256.file(archive).hexdigest+'  validation-evidence.tar.gz'
