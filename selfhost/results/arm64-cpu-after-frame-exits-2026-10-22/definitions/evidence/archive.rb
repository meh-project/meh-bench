require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);main=File.expand_path('../../..',b)
r=main+'/bench/selfhost/results/arm64-cpu-after-frame-exits-2026-10-22'
raise 'profile incomplete' unless File.file?(b+'/DONE')
other=main+'/.bench-work/evidence/arm64-frame-exits/compiler-pairs'
caches=%w[baseline candidate].map{|x|other+'/cache-'+x}
raise 'missing retained cache' unless caches.all?{|p|File.directory?(p)}
manifest=b+'/payload.sha256'
files=([b]+caches).flat_map{|d|Dir.glob(d+'/**/*',File::FNM_DOTMATCH)}.select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file? && p!=manifest}.sort
records=files.map{|p|[p.delete_prefix(main+'/'),File.size(p),Digest::SHA256.file(p).hexdigest]}
File.write(manifest,records.map{|p,z,h|h+'  '+p+"\n"}.join)
records << [manifest.delete_prefix(main+'/'),File.size(manifest),Digest::SHA256.file(manifest).hexdigest]
list=r+'/payload.list';File.write(list,records.map(&:first).join("\n")+"\n")
s,e,v=Open3.capture3('du','-sk',main+'/.bench-work');raise e unless v.success?
raise 'archive restoration reserve' unless s.split.first.to_i*1024+records.sum{|p,z,h|z}+20_000_000<3_000_000_000
archive=r+'/evidence.tar.gz';raise 'archive exists' if File.exist?(archive)
raise 'archive failed' unless system('tar','-czf',archive,'-C',main,'-T',list)
raise 'gzip failed' unless system('gzip','-t',archive)
check=main+'/.bench-work/evidence/arm64-cpu-after-frame-exits-check'
raise 'check exists' if File.exist?(check)
FileUtils.mkdir(check);raise 'extraction failed' unless system('tar','-xzf',archive,'-C',check)
File.open(r+'/archive-check.log','w') do |log|
 records.each do |p,z,h|
  f=check+'/'+p
  raise 'extraction mismatch '+p unless File.size(f)==z && Digest::SHA256.file(f).hexdigest==h
  log.puts p+': OK'
 end
 actual=Dir.glob(check+'/**/*',File::FNM_DOTMATCH).select{|p|!['.','..'].include?(File.basename(p)) && File.lstat(p).file?}.map{|p|p.delete_prefix(check+'/')}.sort
 raise 'complete inventory mismatch' unless actual==records.map(&:first).sort
end
records.each{|p,z,h|raise 'closing original '+p unless File.size(main+'/'+p)==z && Digest::SHA256.file(main+'/'+p).hexdigest==h}
File.write(r+'/SHA256SUMS',Digest::SHA256.file(archive).hexdigest+'  evidence.tar.gz' +"\n")
FileUtils.rm_r(check)
retire=[b+'/compiler-cache',b+'/warm-output',*caches]
File.write(b+'/retired-paths.txt',retire.join("\n")+"\n")
retire.each{|p|raise 'retirement path absent '+p unless File.exist?(p);File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p)}
puts "Verified complete independent extraction, sizes, per-file hashes, inventory and closing originals (#{records.size} files). Only three completed caches and byte-identical warm output copy retired. Native recordings, XML, readers, current producer and output remain."
puts Digest::SHA256.file(archive).hexdigest+'  evidence.tar.gz'
