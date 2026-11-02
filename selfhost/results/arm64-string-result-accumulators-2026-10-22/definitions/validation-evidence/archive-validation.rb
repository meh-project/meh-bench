require 'digest'; require 'fileutils'; require 'open3'; require 'tempfile'; require 'zlib'; require 'rubygems/package'
b = File.expand_path(__dir__); root = File.expand_path('../../..', b)
r = root + '/bench/selfhost/results/arm64-string-result-accumulators-2026-10-22'
raise 'incomplete screen or controls' unless %w[extra-checks/DONE policies/DONE programmes/DONE programmes-baseline/DONE memory/DONE programme-memory/DONE resources-DONE].all? { |p| File.file?(b+'/'+p) }
FileUtils.mkdir_p(r)
manifest = b + '/validation-payload.sha256'
paths=Dir.glob(b+'/*').select { |p| File.file?(p) }
%w[extra-checks policies programmes programmes-baseline memory programme-memory compiler-pairs/cache-baseline compiler-pairs/cache-candidate].each { |p| paths.concat(Dir.glob(b+'/'+p+'/**/*',File::FNM_DOTMATCH)) }
paths << b+'/runtime/input'
original=main=File.expand_path('../../..',b)
retired_cache=original+'/.bench-work/evidence/arm64-local-list-stores/programmes/build-cache'
frozen_library=original+'/.bench-work/worktrees/arm64-local-list-stores'
[retired_cache,frozen_library].each { |p| paths.concat(Dir.glob(p+'/**/*',File::FNM_DOTMATCH)) }
files=paths.select { |p| !['.','..'].include?(File.basename(p)) && File.lstat(p).file? && p!=manifest }.uniq.sort
records = files.map { |p| [p.delete_prefix(root+'/'), File.size(p), Digest::SHA256.file(p).hexdigest] }
File.write(manifest, records.map { |p,z,h| h+'  '+p+"\n" }.join)
records << [manifest.delete_prefix(root+'/'), File.size(manifest), Digest::SHA256.file(manifest).hexdigest]
list = r+'/validation-payload.list'; File.write(list, records.map(&:first).join("\n")+"\n")
s,e,v = Open3.capture3('du','-sk',root+'/.bench-work'); raise e unless v.success?
raise 'single-file extraction reserve' unless s.split.first.to_i*1024+records.map { |p,z,h| z }.max+20_000_000 < 3_000_000_000
a = r+'/validation-evidence.tar.gz'; raise 'archive exists' if File.exist?(a)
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
File.open(r+'/validation-verification-check.log','w') do |log|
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
File.open(r+'/SHA256SUMS','a') { |f| f.puts Digest::SHA256.file(a).hexdigest+'  validation-evidence.tar.gz' }
retire=%w[compiler-pairs/cache-baseline compiler-pairs/cache-candidate policies/cache extra-checks/cache-direct extra-checks/cache-llvm memory/baseline/output memory/candidate/output runtime/input]
File.write(b+'/validation-retired-paths.txt',retire.map { |p| b+'/'+p }.join("\n")+"\n")
retire=retire.map { |p| b+'/'+p }+[retired_cache,frozen_library]
File.write(b+'/validation-retired-paths.txt',retire.join("\n")+"\n")
retire.each { |p|  raise 'retirement absent '+p unless File.exist?(p); File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
puts "Verified complete sequential extraction, PAX metadata, sizes/SHA, hardlinks, inventory, gzip trailer and closing originals before retiring completed role/test/dependency caches, frozen library and duplicate resource outputs/input. All producers, programme images and raw observations retained."
