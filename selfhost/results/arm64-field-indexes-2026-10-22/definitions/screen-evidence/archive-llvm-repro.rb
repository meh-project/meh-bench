require 'digest';require 'fileutils';require 'open3'
b=File.expand_path(__dir__)
names=%w[unit.ll unit-debug.meh debug-setup.sh emit-ir-file.log]+Dir.glob(b+'/debug/lookup/*').map { |p| p.delete_prefix(b+'/') }
records=names.map { |p| [p,File.size(b+'/'+p),Digest::SHA256.file(b+'/'+p).hexdigest] }
a=b+'/llvm-fixture-repro.tar.gz'; raise 'archive exists' if File.exist?(a)
s,e,v=Open3.capture3('tar','-czf',a,'-C',b,*names); raise e unless v.success?
check=b+'/llvm-repro-check'; raise 'check exists' if File.exist?(check);FileUtils.mkdir(check)
s,e,v=Open3.capture3('tar','-xzf',a,'-C',check); raise e unless v.success?
records.each { |p,z,h| raise 'repro extraction '+p unless File.size(check+'/'+p)==z && Digest::SHA256.file(check+'/'+p).hexdigest==h }
records.each { |p,z,h| raise 'closing repro '+p unless File.size(b+'/'+p)==z && Digest::SHA256.file(b+'/'+p).hexdigest==h }
File.write(b+'/llvm-repro.sha256',records.map { |p,z,h| [p,z,h].join("\t")+"\n" }.join)
FileUtils.rm_r(check)
File.unlink(b+'/unit.ll')
puts 'LLVM fixture IR/source/log reproduction independently extracted and compared; only the large original IR working copy retired.'
puts Digest::SHA256.file(a).hexdigest+'  llvm-fixture-repro.tar.gz'
