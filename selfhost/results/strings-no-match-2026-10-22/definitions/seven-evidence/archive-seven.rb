require 'digest'; require 'fileutils'; require 'open3'; require 'tempfile'; require 'zlib'; require 'rubygems/package'
b = File.expand_path(__dir__); root = File.expand_path('../../..', b)
r = root + '/bench/selfhost/results/strings-no-match-2026-10-22'
raise 'measurements incomplete' unless %w[SEVEN-DONE micro/CONFIRMED].all? { |p| File.file?(b+'/'+p) }
FileUtils.mkdir_p(r)
manifest = b + '/seven-payload.sha256'
files = ([File.expand_path(__FILE__)] + Dir.glob(b+'/**/*', File::FNM_DOTMATCH)).select { |p| !['.','..'].include?(File.basename(p)) && File.lstat(p).file? && p != manifest }.uniq.sort
records = files.map { |p| [p.delete_prefix(root+'/'), File.size(p), Digest::SHA256.file(p).hexdigest] }
File.write(manifest, records.map { |p,z,h| h+'  '+p+"\n" }.join)
records << [manifest.delete_prefix(root+'/'), File.size(manifest), Digest::SHA256.file(manifest).hexdigest]
list = b+'/seven-payload.list'; File.write(list, records.map(&:first).join("\n")+"\n")
s,e,v = Open3.capture3('du','-sk',root+'/.bench-work'); raise e unless v.success?
raise 'single-file extraction reserve' unless s.split.first.to_i*1024+records.map { |p,z,h| z }.max+20_000_000 < 3_000_000_000
a = File.expand_path('~/.local/share/meh/benchmark-archives')+'/bench/selfhost/results/strings-no-match-2026-10-22/seven-evidence.tar.gz'; FileUtils.mkdir_p(File.dirname(a)); raise 'archive exists' if File.exist?(a)
raise 'tar failed' unless system({'COPYFILE_DISABLE'=>'1'}, 'tar','-czf',a,'-C',root,'-T',list)
expected = records.map { |p,z,h| [p,[z,h]] }.to_h
def pax_records(data)
 out={}; offset=0
 while offset<data.bytesize
  space=data.index(' ',offset); raise 'PAX record length' unless space
  length=Integer(data.byteslice(offset,space-offset)); raise 'PAX record boundary' unless length>space-offset+2 && offset+length<=data.bytesize
  record=data.byteslice(space+1,offset+length-space-1); raise 'PAX newline' unless record.end_with?("\n")
  key,value=record.delete_suffix("\n").split('=',2); raise 'PAX key/value' unless value
  out[key]=value; offset+=length
 end
 out
end
seen=[]; links=[]; pending={}; global={}
File.open(b+'/seven-extraction.log','w') do |log|
 Zlib::GzipReader.open(a) do |gz|
  Gem::Package::TarReader.new(gz) do |tar|
   tar.each do |entry|
    kind=entry.header.typeflag
    if kind=='x' || kind=='g'
     fields=pax_records(entry.read)
     kind=='g' ? global.merge!(fields) : pending.merge!(fields)
     next
    end
    fields=global.merge(pending); pending={}
    p=(fields['path'] || entry.full_name).delete_prefix('./')
    next if kind=='5'
    raise 'unexpected entry '+p unless expected.key?(p) && !seen.include?(p)
    z,h=expected.fetch(p)
    if kind=='1'
     links << [p,(fields['linkpath'] || entry.header.linkname).delete_prefix('./')]
    else
     raise 'unexpected payload type '+p unless entry.file?
     Tempfile.create('archive-payload-',b) do |file|
      while (chunk=entry.read(65536)) && !chunk.empty?; file.write(chunk); end
      file.flush
      raise 'extracted payload '+p unless File.size(file.path)==z && Digest::SHA256.file(file.path).hexdigest==h
     end
    end
    seen << p; log.puts p+': OK'
   end
  end
  gz.read(65536) until gz.eof?
 end
 raise 'dangling PAX metadata' unless pending.empty?
 links.each { |p,target| raise 'hardlink '+p unless seen.include?(target) && expected.fetch(p)==expected.fetch(target) }
 raise 'complete inventory' unless seen.sort==expected.keys.sort
 expected.each { |p,(z,h)| raise 'closing original '+p unless File.size(root+'/'+p)==z && Digest::SHA256.file(root+'/'+p).hexdigest==h }
 log.puts "Independent sequential file extraction, PAX paths/linkpaths, size/SHA, hardlinks, full inventory, gzip trailer and closing originals passed (#{seen.size} files)."
end
File.open(r+'/SHA256SUMS','a') { |f| f.puts Digest::SHA256.file(a).hexdigest+'  seven-evidence.tar.gz' }
File.open(a,'r+') { |f| f.fsync }; File.symlink(a,r+'/seven-evidence.tar.gz')
retire=%w[compiler-pairs/cache-baseline compiler-pairs/cache-candidate compiler-pairs/builders compiler-pairs/outputs compiler-pairs/mehc]
File.write(b+'/seven-retired-paths.txt',retire.map { |p| b+'/'+p }.join("\n")+"\n")
retire.each { |p| p=b+'/'+p; raise 'retirement absent '+p unless File.exist?(p); File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
summary = "Verified #{seen.size} seven-pair payloads by complete independent sequential extraction, PAX metadata, sizes/SHA-256, hardlinks, inventory, gzip trailer and closing originals.\nRetired only completed compiler comparison role caches and duplicate images; original producers, probe programme and all observations remain.\n"
File.write(r+'/seven-verification.log', summary + Digest::SHA256.file(a).hexdigest + "  seven-evidence.tar.gz\n")
puts summary
