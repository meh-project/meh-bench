require 'digest';require 'fileutils';require 'zlib';require 'rubygems/package'
main=File.expand_path('../../..',__dir__)
b=main+'/.bench-work/evidence/arm64-cpu-after-multiple-returns'
a=main+'/bench/selfhost/results/arm64-cpu-after-multiple-returns-2026-10-22/evidence.tar.gz'
sha='8f66a595a33cca023caa05209d6e668cbc135a230c44007da480374117f4be03'
raise 'profile archive identity' unless Digest::SHA256.file(a).hexdigest==sha
retire=%w[compiler.xml probe.xml compiler.trace probe.trace output].map { |p| b+'/'+p }
files=retire.flat_map { |p| File.directory?(p) ? Dir.glob(p+'/**/*').select { |f| File.file?(f) } : [p] }
records=files.map { |p| [p.delete_prefix(main+'/'),[File.size(p),Digest::SHA256.file(p).hexdigest]] }.to_h
seen=[]; links=[]
Zlib::GzipReader.open(a) do |gz|
 Gem::Package::TarReader.new(gz) do |tar|
  tar.each do |entry|
   p=entry.full_name.delete_prefix('./'); next unless records.key?(p)
   z,h=records.fetch(p)
   if entry.header.typeflag=='1'
    links << [p,entry.header.linkname.delete_prefix('./')]
   else
    raise 'payload type '+p unless entry.file?
    d=Digest::SHA256.new
    while (chunk=entry.read(65536)) && !chunk.empty?; d.update(chunk); end
    raise 'archived payload '+p unless entry.header.size==z && d.hexdigest==h
   end
   seen << p
  end
 end
 gz.read(65536) until gz.eof?
end
links.each { |p,t| raise 'hardlink '+p unless seen.include?(t) && records.fetch(p)==records.fetch(t) }
raise 'complete selected inventory' unless seen.sort==records.keys.sort
records.each { |p,(z,h)| raise 'closing original '+p unless File.size(main+'/'+p)==z && Digest::SHA256.file(main+'/'+p).hexdigest==h }
File.write(__dir__+'/retired-profile-raw.tsv',"archive_sha256\tpath\tbytes\tsha256\n"+records.map { |p,(z,h)| [sha,p,z,h].join("\t")+"\n" }.join)
retire.each { |p| File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
puts 'Verified archived selected payloads, link identities, full inventory/stream and closing originals before retirement. Full profile archive, analysis, tools and accepted producer remain.'
