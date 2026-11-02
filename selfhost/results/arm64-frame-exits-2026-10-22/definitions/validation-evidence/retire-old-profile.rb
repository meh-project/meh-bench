require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);p=File.expand_path('../arm64-cpu-after-encl3',b)
a=p+'/evidence.tar.gz';sha='20cdc962d76d5146a96ee127880b9c7935b26a654d8e1fded2cf4cf134ada0bc'
raise 'archive identity' unless Digest::SHA256.file(a).hexdigest==sha
capture=lambda{|*args|s,e,r=Open3.capture3(*args);raise e unless r.success?;s}
manifest=capture.call('tar','-xOf',a,'payload.sha256').lines.map{|l|h,n=l.chomp.split('  ',2);[n,h]}.to_h
sizes=capture.call('tar','-xOf',a,'payload.sizes.tsv').lines.drop(1).map{|l|n,z=l.chomp.split("\t");[n,Integer(z)]}.to_h
wanted=%w[compiler.xml probe.xml target-calls.asm producer/mehc output compiler.trace probe.trace probe.dSYM probe]
paths=manifest.keys.select{|n|wanted.any?{|x|n==x || n.start_with?(x+'/')}}
raise 'empty request' if paths.empty?
paths.each{|n|f=p+'/'+n;raise 'original '+n unless File.file?(f) && File.size(f)==sizes.fetch(n) && Digest::SHA256.file(f).hexdigest==manifest.fetch(n)}
list=b+'/old-profile-selected.list';File.write(list,paths.join("\n")+"\n")
Open3.popen3('tar','-xOf',a,'-T',list) do |i,o,e,w|
 i.close;t=Thread.new{e.read}
 paths.each do |n|
  d=Digest::SHA256.new;remaining=sizes.fetch(n)
  while remaining>0
   s=o.read([remaining,65536].min);raise 'short '+n unless s && !s.empty?;remaining-=s.bytesize;d.update(s)
  end
  raise 'extracted '+n unless d.hexdigest==manifest.fetch(n)
 end
 raise 'extra archive stream' unless o.read(1).nil?
 raise t.value unless w.value.success?
end
raise 'closing archive' unless Digest::SHA256.file(a).hexdigest==sha
paths.each{|n|raise 'closing '+n unless Digest::SHA256.file(p+'/'+n).hexdigest==manifest.fetch(n) && File.size(p+'/'+n)==sizes.fetch(n)}
File.write(b+'/retired-old-profile.tsv',"archive\tpath\tbytes\tsha256\n"+paths.map{|n|[sha,p+'/'+n,sizes.fetch(n),manifest.fetch(n)].join("\t")+"\n"}.join)
wanted.each{|n|FileUtils.rm_r(p+'/'+n) if File.exist?(p+'/'+n)}
puts "Retired #{paths.size} authenticated old profile payload files (#{paths.sum{|n|sizes.fetch(n)}} bytes); complete original archive retained"
