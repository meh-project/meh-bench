require 'open3'
require 'digest'
r=File.dirname(__FILE__)
File.open("#{r}/general-text-identities.tsv",'w') do |out|
 out.puts "fixture\tbaseline_text_sha256\tcandidate_text_sha256"
 Dir.glob("#{r}/general-verified/builds/*").sort.each do |path|
  hashes=%w[baseline-direct darwin-arm64].map do |v|
   s,e,status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-s','--section=__text',"#{path}/#{v}/program"); abort e unless status.success?
   bytes=s.lines.map { |l| m=l.match(/^\s*[0-9a-f]+\s+((?:[0-9a-f]{8}\s+){1,4})/); m && m[1].split.join }.compact.join
   abort 'no code' if bytes.empty?
   Digest::SHA256.hexdigest([bytes].pack('H*'))
  end
  out.puts [File.basename(path),*hashes].join("\t")
 end
end
