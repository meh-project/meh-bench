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
