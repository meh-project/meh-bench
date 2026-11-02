require 'digest'; require 'fileutils'; require 'open3'; require 'tempfile'; require 'zlib'; require 'rubygems/package'
b = File.expand_path(__dir__); root = File.expand_path('../../..', b)
r = root + '/bench/selfhost/results/arm64-string-result-accumulators-2026-10-22'
raise 'incomplete screen or controls' unless %w[COMPARE-DONE OPTIMISED-CHECK-DONE CONTROLS-DONE EMITTED-DONE].all? { |p| File.file?(b+'/'+p) }
FileUtils.mkdir_p(r)
manifest = b + '/screen-payload.sha256'
files = Dir.glob(b+'/**/*', File::FNM_DOTMATCH).select { |p| !['.','..'].include?(File.basename(p)) && File.lstat(p).file? && p != manifest }.sort
records = files.map { |p| [p.delete_prefix(root+'/'), File.size(p), Digest::SHA256.file(p).hexdigest] }
File.write(manifest, records.map { |p,z,h| h+'  '+p+"\n" }.join)
records << [manifest.delete_prefix(root+'/'), File.size(manifest), Digest::SHA256.file(manifest).hexdigest]
list = r+'/screen-payload.list'; File.write(list, records.map(&:first).join("\n")+"\n")
s,e,v = Open3.capture3('du','-sk',root+'/.bench-work'); raise e unless v.success?
raise 'single-file extraction reserve' unless s.split.first.to_i*1024+records.map { |p,z,h| z }.max+20_000_000 < 3_000_000_000
a = r+'/screen-evidence.tar.gz'; raise 'archive exists' if File.exist?(a)
raise 'tar failed' unless system({'COPYFILE_DISABLE'=>'1'}, 'tar','-czf',a,'-C',root,'-T',list)
expected = records.map { |p,z,h| [p,[z,h]] }.to_h
seen = []; links = []
File.open(r+'/screen-archive-check.log','w') do |log|
 Zlib::GzipReader.open(a) do |gz|
  Gem::Package::TarReader.new(gz) do |tar|
   tar.each do |entry|
    p = entry.full_name.delete_prefix('./')
    next if ['x','g','5'].include?(entry.header.typeflag)
    raise 'unexpected entry '+p unless expected.key?(p) && !seen.include?(p)
    z,h = expected.fetch(p)
    if entry.header.typeflag == '1'
     links << [p, entry.header.linkname.delete_prefix('./')]
    else
     raise 'unexpected entry type '+p unless entry.file?
     Tempfile.create('archive-payload-', b) do |file|
      while (chunk=entry.read(65536)) && !chunk.empty?; file.write(chunk); end
      file.flush
      raise 'extracted payload '+p unless File.size(file.path)==z && Digest::SHA256.file(file.path).hexdigest==h
     end
    end
    seen << p; log.puts p+': OK'
   end
  end
  # Consume the complete gzip stream and validate its trailer/CRC.
  gz.read(65536) until gz.eof?
 end
 links.each { |p,target| raise 'hardlink identity '+p unless seen.include?(target) && expected.fetch(p)==expected.fetch(target) }
 raise 'complete inventory' unless seen.sort == expected.keys.sort
 records.each { |p,z,h| raise 'closing original '+p unless File.size(root+'/'+p)==z && Digest::SHA256.file(root+'/'+p).hexdigest==h }
 log.puts "Independent sequential file extraction, per-file size/SHA, hardlink identity, complete inventory, gzip trailer and closing originals passed (#{records.size} files)."
end
File.write(r+'/SHA256SUMS',Digest::SHA256.file(a).hexdigest+'  screen-evidence.tar.gz'+"\n")
retire = %w[test-cache build-cache compiler-pairs/validation-cache-baseline compiler-pairs/validation-cache-candidate compiler-pairs/outputs]
File.write(b+'/screen-retired-paths.txt',retire.map { |p| b+'/'+p }.join("\n")+"\n")
retire.each { |p| p=b+'/'+p; raise 'retirement absent '+p unless File.exist?(p); File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
puts "Verified #{records.size} files with sequential independent extraction before retiring only completed caches and duplicate outputs. Producers, source patches, raw measurements and full archive retained."
