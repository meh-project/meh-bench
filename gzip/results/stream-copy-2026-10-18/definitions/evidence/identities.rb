require 'open3'
require 'digest'
root=File.dirname(__FILE__)
File.open(root+'/code-identities.tsv','w') do |f|
 f.puts "variant\tfile_bytes\tfile_sha256\ttext_bytes\ttext_sha256"
 %w[baseline span-candidate match-candidate candidate production production-symbols].each do |v|
  path=root+'/stream/'+v
  next unless File.exist?(path)
  out,err,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-s','--section=__text',path)
  abort err unless status.success?
  bytes=out.lines.map { |l| m=l.match(/^\s*[0-9a-f]+\s+((?:[0-9a-f]{8}\s+){1,4})/); m && m[1].split.join }.compact.join
  abort 'empty text' if bytes.empty?
  f.puts [v,File.size(path),Digest::SHA256.file(path).hexdigest,bytes.length/2,Digest::SHA256.hexdigest([bytes].pack('H*'))].join("\t")
 end
end
