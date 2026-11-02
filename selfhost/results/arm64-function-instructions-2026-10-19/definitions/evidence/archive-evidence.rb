require 'find'
require 'fileutils'
require 'digest'
work=File.expand_path(__dir__)
out=File.expand_path(ARGV.fetch(0))
raise 'new staging directory outside measurement tree required' if File.exist?(out) || out==work || out.start_with?(work+'/')
%w[preparation/PREPARED preparation/equivalence/DONE MEASURED profiles/DONE validation/VALIDATED measurement-verification.txt].each do |rel|
 raise "incomplete evidence: #{rel}" unless File.file?(work+'/'+rel)
end
raise 'committed source differs from measured source' unless File.binread(work+'/committed-source.patch')==File.binread(work+'/preparation/source.patch')
FileUtils.mkdir_p(out)
files=[]
omissions=[]
payload_extensions=%w[.o .obj .a .dylib .so .dll .exe .bc .ll .s .asm]
magic_payloads=%w[cffaedfe cefaedfe feedface feedfacf cafebabe bebafeca cafebabf bfbafeca 7f454c46 4243c0de dec0170b 213c6172]
Find.find(work) do |path|
 next if path==work
 rel=path.sub(work+'/', '')
 name=File.basename(path)
 if File.symlink?(path)
  omissions << [rel,'symbolic-link',File.readlink(path)]
  next
 end
 if File.directory?(path)
  if name.match?(/\Acaches?(?:-|\z)|-cache\z/) || name=='objects'
   omissions << [rel,'generated-payload-directory','']
   Find.prune
  end
  next
 end
 next unless File.file?(path)
 reason=nil
 reason='object/IR/assembly payload' if payload_extensions.include?(File.extname(path)) || name.end_with?('.tar.gz')
 reason='filesystem metadata' if name=='.DS_Store'
 prefix=File.binread(path,4) || ''
 reason='binary payload magic' if magic_payloads.include?(prefix.unpack('H*')[0])
 if reason
  omissions << [rel,reason,File.size(path)]
  next
 end
 raise "unexpected large evidence file: #{rel}" if File.size(path)>32*1024*1024
 raise 'archive manifest name collision' if %w[SHA256SUMS payload-omissions.tsv].include?(rel)
 target=File.join(out,rel)
 FileUtils.mkdir_p(File.dirname(target))
 FileUtils.cp(path,target)
 files << rel
end
File.write(out+'/payload-omissions.tsv',"path\treason\tsize_or_target\n"+omissions.sort.map { |row| row.join("\t")+"\n" }.join)
files << 'payload-omissions.tsv'
File.write(out+'/SHA256SUMS',files.sort.map { |rel| "#{Digest::SHA256.file(out+'/'+rel).hexdigest}  #{rel}\n" }.join)
puts "#{files.length} evidence files staged; generated caches, binaries, objects and IR/assembly payloads omitted with inventory"
