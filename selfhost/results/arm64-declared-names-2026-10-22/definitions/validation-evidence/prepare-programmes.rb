require 'digest';require 'open3';require 'fileutils'
b=File.expand_path(__dir__);old=File.expand_path('../arm64-local-list-stores',b);a=old+'/programmes.tar.gz'
sha='01beb487a352b4442b97fdaeff858414df93a73a097e647d3286d1316468b7dc'
raise 'programme archive identity' unless Digest::SHA256.file(a).hexdigest==sha
capture=lambda{|*args|s,e,r=Open3.capture3(*args);raise e unless r.success?;s}
records=capture.call('tar','-xOf',a,'programmes.payload.sha256').lines.map{|l|h,p=l.chomp.split('  ',2);[p,h]}.to_h
fixtures=File.readlines(old+'/programmes/fixtures.txt',chomp:true)
raise 'fixture inventory' unless fixtures.size==13 && fixtures.uniq.size==13
File.open(b+'/restored-programme-images.tsv','w') do |log|
 log.puts "archive\tpath\tbytes\tsha256\trestored"
 fixtures.each do |f|
  %w[baseline-direct darwin-arm64 llvm].each do |role|
   member='programmes/builds/'+f+'/'+role+'/program';path=old+'/'+member;expected=records.fetch(member);restored=false
   if !File.file?(path)
    bytes=capture.call('tar','-xOf',a,member);raise 'restore identity '+member unless Digest::SHA256.hexdigest(bytes)==expected
    FileUtils.mkdir_p(File.dirname(path));File.binwrite(path,bytes);File.chmod(0755,path);restored=true
   end
   raise 'original identity '+member unless Digest::SHA256.file(path).hexdigest==expected
   log.puts [sha,path,File.size(path),expected,restored].join("\t")
  end
 end
end
raise 'archive closing identity' unless Digest::SHA256.file(a).hexdigest==sha
source=File.read(File.expand_path('../arm64-class-fallback/programmes.rb',b))
source=source.sub("b+'/compare-DONE'","b+'/SEVEN-DONE'")
source=source.gsub('worktrees/arm64-class-fallback','worktrees/arm64-declared-names')
source=source.sub('e5c69c19cc43ef70dea166374ca2825180b656c9f09e6948e366c51adcb0408f','8f73d2be6226d23811bc6e3bb106064461e1957b189d90f4ef1ff55aba46191b')
start=source.index(" if rel.start_with?('stdlib/')");finish=source.index("\n end",start)
raise 'old library equality block' unless start && finish
source[start..finish+4]=''
# All fixtures and original library paths stay frozen. Validate that library
# against its archived inventory rather than assuming newer POOKA files match.
source=source.sub("[prior+'/fixtures.txt']", "[prior+'/fixtures.txt',prior+'/source-files.sha256']")
pos="# Keep original fixture, stdlib, output and runtime-wrapper cache pathnames."
insert=<<'CHECK'
File.readlines(prior+'/source-files.sha256').each do |line|
 sha,rel=line.chomp.split('  ',2);next unless rel.start_with?('stdlib/')
 path=oldtree+'/'+rel;raise 'frozen stdlib changed: '+rel unless Digest::SHA256.file(path).hexdigest==sha
 guards[path]=sha
end
CHECK
source=source.sub(pos,insert+pos)
File.write(b+'/programmes.rb',source)
