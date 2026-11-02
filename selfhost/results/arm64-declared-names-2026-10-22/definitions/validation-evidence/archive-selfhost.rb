require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);main=File.expand_path('../../..',b);r=main+'/bench/selfhost/results/arm64-declared-names-2026-10-22'
raise 'selfhost incomplete' unless File.file?(b+'/selfhost/DONE')
manifest=b+'/selfhost-payload.sha256'
files=Dir.glob(b+'/selfhost/**/*',File::FNM_DOTMATCH)+Dir.glob(b+'/selfhost*')
files=files.select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file? && p!=manifest}.uniq.sort
records=files.map{|p|[p.delete_prefix(b+'/'),File.size(p),Digest::SHA256.file(p).hexdigest]}
File.write(manifest,records.map{|p,z,h|h+'  '+p+"\n"}.join)
records << ['selfhost-payload.sha256',File.size(manifest),Digest::SHA256.file(manifest).hexdigest]
list=r+'/selfhost-payload.list';File.write(list,records.map(&:first).join("\n")+"\n")
s,e,v=Open3.capture3('du','-sk',main+'/.bench-work');raise e unless v.success?
raise 'restoration reserve' unless s.split.first.to_i*1024+records.sum{|p,z,h|z}+20_000_000<3_000_000_000
archive=r+'/selfhost-evidence.tar.gz';raise 'archive exists' if File.exist?(archive)
raise 'archive failed' unless system('tar','-czf',archive,'-C',b,'-T',list)
raise 'gzip failed' unless system('gzip','-t',archive)
check=main+'/.bench-work/evidence/arm64-declared-names-selfhost-check';raise 'check exists' if File.exist?(check)
FileUtils.mkdir(check);raise 'extraction failed' unless system('tar','-xzf',archive,'-C',check)
File.open(r+'/selfhost-archive-check.log','w') do |log|
 records.each{|p,z,h|f=check+'/'+p;raise 'extraction '+p unless File.size(f)==z && Digest::SHA256.file(f).hexdigest==h;log.puts p+': OK'}
 actual=Dir.glob(check+'/**/*',File::FNM_DOTMATCH).select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file?}.map{|p|p.delete_prefix(check+'/')}.sort
 raise 'inventory mismatch' unless actual==records.map(&:first).sort
end
records.each{|p,z,h|raise 'closing '+p unless File.size(b+'/'+p)==z && Digest::SHA256.file(b+'/'+p).hexdigest==h}
File.open(r+'/SHA256SUMS','a'){|f|f.puts Digest::SHA256.file(archive).hexdigest+'  selfhost-evidence.tar.gz'}
FileUtils.rm_r(check)
retire=%w[selfhost/stages/first-cache selfhost/stages/second-cache selfhost/stages/third-cache selfhost/stages/first selfhost/stages/second]
File.write(b+'/selfhost-retired-paths.txt',retire.join("\n")+"\n")
retire.each{|p|f=b+'/'+p;raise 'retirement absent '+p unless File.exist?(f);File.directory?(f) ? FileUtils.rm_r(f) : File.unlink(f)}
puts "Verified independent extraction of #{records.size} files, complete inventory, sizes and SHA-256, then closing originals; retired only completed old stages/caches. Normal third retained."
puts Digest::SHA256.file(archive).hexdigest+'  selfhost-evidence.tar.gz'
