require 'digest'; require 'fileutils'; require 'tempfile'; require 'zlib'; require 'rubygems/package'
b=File.expand_path(__dir__); root=File.expand_path('../../..',b)
r=root+'/bench/selfhost/results/arm64-string-result-accumulators-2026-10-22'
a=r+'/screen-evidence.tar.gz'; manifest=b+'/screen-payload.sha256'
expected=File.readlines(manifest).map { |s| h,p=s.chomp.split('  ',2); [p,[File.size(root+'/'+p),h]] }.to_h
expected[manifest.delete_prefix(root+'/')]=[File.size(manifest),Digest::SHA256.file(manifest).hexdigest]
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
File.open(r+'/screen-verification-check.log','w') do |log|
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
File.write(r+'/SHA256SUMS',Digest::SHA256.file(a).hexdigest+'  screen-evidence.tar.gz'+"\n")
retire=%w[test-cache build-cache compiler-pairs/validation-cache-baseline compiler-pairs/validation-cache-candidate compiler-pairs/outputs]
File.write(b+'/screen-retired-paths.txt',retire.map { |p| b+'/'+p }.join("\n")+"\n")
retire.each { |p| p=b+'/'+p; raise 'retirement absent '+p unless File.exist?(p); File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
puts "Verified #{seen.size} payloads in the original unchanged archive; PAX metadata resolved before path/inventory checks. Only completed test/build/validation caches and cold output copies retired. Warm role caches, both producers and raw observations retained."
