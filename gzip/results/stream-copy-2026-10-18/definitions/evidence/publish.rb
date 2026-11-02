require 'fileutils'
require 'open3'
require 'digest'
root=File.dirname(__FILE__)
dest='/Users/orb/src/meh/bench/gzip/results/stream-copy-2026-10-18'
Dir[root+'/production-confirmed-*-paired.tsv'].each { |p| FileUtils.cp(p,dest) }
FileUtils.cp(root+'/code-identities.tsv',dest)
paths=Dir[root+'/**/*'].select do |p|
 next false unless File.file?(p)
 rel=p.delete_prefix(root+'/')
 next false if rel.start_with?('cache/','stdlib/','inputs/') || rel=='stream/disassembly.txt'
 rel.match?(/\.(rb|sh|meh|tsv|log|txt|sha256|stdout|stderr|disassembly|patch)$/) || rel=='wrapper'
end.map { |p| p.delete_prefix(root+'/') }.sort
File.write(root+'/archive-files.txt',paths.join("\n")+"\n")
_,err,status=Open3.capture3('tar','-czf',dest+'/evidence.tar.gz','-C',root,'-T',root+'/archive-files.txt')
abort err unless status.success?
File.open(dest+'/SHA256SUMS','w') do |f|
 Dir[dest+'/*'].select { |p| File.file?(p) && File.basename(p)!='SHA256SUMS' }.sort.each { |p| f.puts "#{Digest::SHA256.file(p).hexdigest}  #{File.basename(p)}" }
end
puts "archived #{paths.length} files, #{File.size(dest+'/evidence.tar.gz')} bytes"
