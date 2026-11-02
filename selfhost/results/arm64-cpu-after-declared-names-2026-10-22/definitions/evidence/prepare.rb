require 'digest'
require 'fileutils'
require 'zlib'
require 'rubygems/package'
b = File.expand_path(__dir__)
root = File.expand_path('../../..', b)
old = root + '/.bench-work/evidence/arm64-cpu-after-frame-exits'
a = root + '/bench/selfhost/results/arm64-cpu-after-frame-exits-2026-10-22/evidence.tar.gz'
raise 'prior archive identity' unless Digest::SHA256.file(a).hexdigest == '646bb5406885d781bf7ba451cef1b420f7b982f969590e451fe9aab0d75f836a'
# Verify selected archived payloads directly, without a second disk copy.
selected = %w[read-profile.rb callers.rb controls.rb probe.c record.sh compiler.xml probe.xml]
selected += Dir.glob(old + '/compiler.trace/**/*').select { |p| File.file?(p) }.map { |p| p.delete_prefix(old + '/') }
verified = []
Zlib::GzipReader.open(a) do |gzip|
 Gem::Package::TarReader.new(gzip) do |tar|
  tar.each do |entry|
   next unless entry.file?
   rel = entry.full_name.delete_prefix('./').delete_prefix(old.delete_prefix(root + '/') + '/')
   next unless selected.include?(rel)
   d = Digest::SHA256.new
   while (chunk = entry.read(65536)) && !chunk.empty?; d.update(chunk); end
   p = old + '/' + rel
   raise 'archived content mismatch ' + rel unless File.size(p) == entry.header.size && Digest::SHA256.file(p).hexdigest == d.hexdigest
   verified << rel
  end
 end
end
raise 'selected inventory mismatch' unless verified.sort == selected.sort
%w[read-profile.rb callers.rb controls.rb probe.c record.sh].each { |name| FileUtils.cp(old + '/' + name, b + '/' + name) }
File.write(b + '/reused-tools.sha256', %w[read-profile.rb callers.rb controls.rb probe.c record.sh].map { |p| Digest::SHA256.file(old + '/' + p).hexdigest + '  ' + old + '/' + p + "\n" }.join)
retire = %w[compiler.xml probe.xml compiler.trace].map { |p| old + '/' + p }
File.write(b + '/prior-raw-retirement.txt', "Verified against archive SHA256 646bb5406885d781bf7ba451cef1b420f7b982f969590e451fe9aab0d75f836a before retirement; restore these paths before replaying historical manifests.\n" + retire.join("\n") + "\n")
retire.each { |p| File.directory?(p) ? FileUtils.rm_r(p) : File.unlink(p) }
s = File.read(b + '/record.sh').gsub('arm64-cpu-after-frame-exits', 'arm64-cpu-after-declared-names')
File.write(b + '/record.sh', s)
producer = root + '/.bench-work/evidence/arm64-declared-names/mehc'
raise 'accepted producer' unless Digest::SHA256.file(producer).hexdigest == '0adf11098a1d3a3cb6d7d3c05d7700872647051178105d7faa5fb8979760eb09'
File.link(producer, b + '/producer/mehc')
File.write(b + '/policy', "Source main caf93fb1; complete compiler/library/scripts content matches tested checkpoint 730e9306. Accepted symbol-bearing static normal-runtime balanced generic/neon producer. Full-runtime compiler workload with one worker/shard and its own warmed dependency cache. Fresh native checksum/caller/idle controls and ten reader controls precede compiler profile; closing source/tool/producer/revision/status guards. Initial 200MB and per-export 60MB reserves retain the 3GB ceiling. Prior raw files retired only after authenticated streaming archive comparisons. Profile weights are not speed or heap measurements.\n")
puts 'Authenticated tools copied, archived prior raw files retired, accepted producer linked.'
