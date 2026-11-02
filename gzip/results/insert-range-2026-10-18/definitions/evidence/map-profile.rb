require 'open3'; require 'digest'
out=File.dirname(__FILE__)
hashes=%w[profile profile-symbols].map do |file|
 dump, err, status=Open3.capture3('/opt/homebrew/opt/llvm/bin/llvm-objdump','-s','--section=__text',"#{out}/#{file}")
 abort err unless status.success?
 bytes=dump.lines.map { |l| m=l.match(/^\s*[0-9a-f]+\s+((?:[0-9a-f]{8}\s+){1,4})/); m && m[1].split.join }.compact.join
 abort 'missing text' if bytes.empty?
 [file,Digest::SHA256.hexdigest([bytes].pack('H*'))]
end
abort 'profile text differs' unless hashes.map(&:last).uniq.length==1
File.write("#{out}/profile-text.tsv",hashes.map { |r| r.join("\t") }.join("\n")+"\n")
symbols,err,status=Open3.capture3('xcrun','nm','-n',"#{out}/profile-symbols"); abort err unless status.success?
File.write("#{out}/profile-symbols.txt",symbols)
functions=symbols.lines.map { |l| m=l.match(/^([0-9a-f]+) T (.+)$/); m && [m[1].to_i(16)-0x100000000,m[2]] }.compact
sample=File.read("#{out}/profile.sample.txt")
mapped=sample.gsub(/\?\?\?  \(in profile\)  load address (0x[0-9a-f]+) \+ (0x[0-9a-f]+)/) do
 offset=$2; name=functions.reverse.find { |address,_| address <= offset.to_i(16) }
 name ? "#{name[1]} + #{offset.to_i(16)-name[0]} (in profile)" : "unknown #{offset}"
end
File.write("#{out}/profile-mapped.txt",mapped)
puts mapped.lines[24,16]
