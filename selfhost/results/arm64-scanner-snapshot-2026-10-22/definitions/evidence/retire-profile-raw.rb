require 'digest'; require 'fileutils'; require 'zlib'; require 'rubygems/package'
root = File.expand_path('../../..', __dir__)
b = root + '/.bench-work/evidence/arm64-cpu-after-declared-names'
a = root + '/bench/selfhost/results/arm64-cpu-after-declared-names-2026-10-22/evidence.tar.gz'
raise 'archive identity' unless Digest::SHA256.file(a).hexdigest == 'fcbb992814804963a61e13a52dc69343bc7ac1756e30b432a7087f809611f6ab'
retire = %w[compiler.xml probe.xml compiler.trace].map { |p| b + '/' + p }
files = retire.flat_map { |p| File.directory?(p) ? Dir.glob(p + '/**/*').select { |f| File.file?(f) } : [p] }
records = files.map { |p| [p.delete_prefix(root + '/'), [File.size(p), Digest::SHA256.file(p).hexdigest]] }.to_h
seen = []
Zlib::GzipReader.open(a) do |gz|
 Gem::Package::TarReader.new(gz) do |tar|
  tar.each do |entry|
   p = entry.full_name.delete_prefix('./')
   next unless entry.file? && records.key?(p)
   z,h = records.fetch(p); d = Digest::SHA256.new
   while (chunk = entry.read(65536)) && !chunk.empty?; d.update(chunk); end
   raise 'archived content ' + p unless z == entry.header.size && h == d.hexdigest
   seen << p
  end
 end
end
raise 'inventory' unless seen.sort == records.keys.sort
records.each { |p,(z,h)| raise 'closing original ' + p unless File.size(root+'/'+p)==z && Digest::SHA256.file(root+'/'+p).hexdigest==h }
File.write(__dir__ + '/retired-profile-raw.tsv', records.map { |p,(z,h)| [p,z,h].join("\t") + "\n" }.join)
retire.each { |p| File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
puts 'Authenticated archived raw profile payloads streamed, compared and retired; current analyses, producers and full archive retained.'
